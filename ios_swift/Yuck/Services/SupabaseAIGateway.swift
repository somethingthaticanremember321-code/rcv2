import Foundation

actor SupabaseAIGateway {
    static let shared = SupabaseAIGateway()

    private let supabaseURL = "https://ltxehjhxigulawmknxrx.supabase.co"
    private let publishableKey = "sb_publishable_hWiQx-5Ux1JA_CssBi_qbw_RbtentwU"
    private let session: URLSession
    private let ocrSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 3.5
        config.timeoutIntervalForResource = 6.0
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()
    private var cachedJWT: String?

    init(session: URLSession = .shared) {
        self.session = session
    }

    private func ensureJWT(forceRefresh: Bool = false) async -> String? {
        if !forceRefresh, let jwt = cachedJWT, !jwt.isEmpty {
            return jwt
        }
        guard let url = URL(string: "\(supabaseURL)/auth/v1/signup") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 12
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(publishableKey, forHTTPHeaderField: "apikey")
        req.httpBody = Data("{}".utf8)

        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let token = json["access_token"] as? String, !token.isEmpty {
                cachedJWT = token
                return token
            }
        } catch {
            return nil
        }
        return nil
    }

    private func performData(for request: URLRequest, kind: String) async throws -> (Data, URLResponse) {
        guard kind == "ocr" else {
            return try await session.data(for: request)
        }
        var ocrReq = request
        ocrReq.timeoutInterval = 3.5
        for retry in 0..<2 {
            do {
                let (data, response) = try await ocrSession.data(for: ocrReq)
                if let http = response as? HTTPURLResponse, http.statusCode >= 500, retry == 0 {
                    try? await Task.sleep(for: .milliseconds(250))
                    continue
                }
                return (data, response)
            } catch {
                if retry == 0, !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(250))
                    continue
                }
                throw error
            }
        }
        return try await ocrSession.data(for: ocrReq)
    }

    func complete(
        kind: String,
        messages: [[String: String]],
        timeout: TimeInterval = 24
    ) async -> String {
        guard let url = URL(string: "\(supabaseURL)/functions/v1/ai-proxy") else { return "" }

        let effectiveTimeout = (kind == "ocr") ? min(timeout, 6.0) : timeout
        for attempt in 0..<2 {
            guard let jwt = await ensureJWT(forceRefresh: attempt == 1) else {
                return ""
            }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = effectiveTimeout
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue(publishableKey, forHTTPHeaderField: "apikey")
            req.setValue("Bearer \(jwt)", forHTTPHeaderField: "Authorization")

            let payload: [String: Any] = [
                "kind": kind,
                "messages": messages,
            ]
            req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

            do {
                let (data, response) = try await performData(for: req, kind: kind)
                if let http = response as? HTTPURLResponse {
                    if http.statusCode == 401 && attempt == 0 {
                        cachedJWT = nil
                        continue
                    }
                    guard (200...299).contains(http.statusCode) else { return "" }
                }
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let choices = json["choices"] as? [[String: Any]],
                       let first = choices.first,
                       let message = first["message"] as? [String: Any],
                       let content = message["content"] as? String {
                        return content
                    }
                    if let content = json["content"] as? String {
                        return content
                    }
                }
                return ""
            } catch {
                if attempt == 1 { return "" }
            }
        }
        return ""
    }

    func search(query: String, count: Int = 4, timeout: TimeInterval = 8) async -> [[String: Any]] {
        guard let url = URL(string: "\(supabaseURL)/functions/v1/ai-proxy"),
              let jwt = await ensureJWT() else { return [] }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = timeout
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(publishableKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(jwt)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "kind": "search",
            "query": query,
            "count": count,
        ])
        do {
            let (data, _) = try await session.data(for: req)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]] {
                return results
            }
        } catch {
            return []
        }
        return []
    }
}
