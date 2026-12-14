import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AiLimitReachedException implements Exception {
  final String kind;
  final String message;
  final int? retryAfterSeconds;
  final bool isBurst;

  const AiLimitReachedException(
    this.kind, [
    this.message = 'Daily limit reached',
    this.retryAfterSeconds,
    this.isBurst = false,
  ]);

  @override
  String toString() => 'AiLimitReachedException($kind, retryAfter=$retryAfterSeconds, isBurst=$isBurst): $message';
}

class AiGateway {
  /// Ensure the user has an active anonymous Supabase session.
  static Future<String?> ensureAnonymousSession({bool forceRefresh = false}) async {
    try {
      final client = Supabase.instance.client;
      if (forceRefresh || client.auth.currentSession == null) {
        final res = await client.auth.signInAnonymously();
        final uid = res.user?.id ?? client.auth.currentUser?.id;
        debugPrint('AiGateway: Signed in anonymously as $uid');
        return uid;
      }
      return client.auth.currentUser?.id;
    } catch (e) {
      debugPrint('AiGateway: Anonymous auth error (offline or misconfigured): $e');
      return null;
    }
  }

  static AiLimitReachedException _limitFromException(String kind, FunctionException e) {
    int? retryAfter;
    String reason = '';
    final details = e.details;
    if (details is Map) {
      final rawRetry = details['retry_after'];
      if (rawRetry is num) retryAfter = rawRetry.toInt();
      reason = details['reason']?.toString() ?? '';
    }
    final isBurst = reason == 'user_burst' || reason == 'ip_burst';
    final msg = isBurst
        ? 'Too many requests in a short time. Please wait ${retryAfter ?? 30}s.'
        : 'Daily limit reached. Please try again later or upgrade to Pro.';
    return AiLimitReachedException(kind, msg, retryAfter, isBurst);
  }

  static Future<FunctionResponse> _invokeWithAuthRetry({
    required String kind,
    required Map<String, dynamic> body,
    required Duration timeout,
  }) async {
    await ensureAnonymousSession();
    final client = Supabase.instance.client;
    final effectiveTimeout = kind == 'ocr' && timeout > const Duration(seconds: 6)
        ? const Duration(seconds: 6)
        : timeout;
    var refreshedAuth = false;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await client.functions
            .invoke('ai-proxy', body: body)
            .timeout(effectiveTimeout);
      } on FunctionException catch (e) {
        if (e.status == 429) {
          throw _limitFromException(kind, e);
        }
        if (e.status == 401 && !refreshedAuth && attempt == 0) {
          refreshedAuth = true;
          await ensureAnonymousSession(forceRefresh: true);
          continue;
        }
        if (e.status >= 500 && attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      } on TimeoutException {
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      } on SocketException {
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      }
    }
    return await client.functions
        .invoke('ai-proxy', body: body)
        .timeout(effectiveTimeout);
  }

  /// Sends a completion request exclusively through the authenticated Supabase Edge Function proxy.
  static Future<String> complete({
    required String kind,
    required List<Map<String, String>> messages,
    bool isPro = false,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      final response = await _invokeWithAuthRetry(
        kind: kind,
        body: {
          'kind': kind,
          'messages': messages,
        },
        timeout: timeout,
      );

      final data = response.data;
      if (data is Map && data['choices'] is List && (data['choices'] as List).isNotEmpty) {
        return data['choices'][0]['message']?['content']?.toString() ?? '';
      }
      throw Exception('Empty response from AI server.');
    } on AiLimitReachedException {
      rethrow;
    } on FunctionException catch (e) {
      if (e.status == 429) throw _limitFromException(kind, e);
      debugPrint('AiGateway: Proxy FunctionException(${e.status})');
      throw Exception('Unable to complete AI request (${e.status}).');
    } catch (e) {
      debugPrint('AiGateway: Proxy request error: $e');
      throw Exception('Unable to reach AI server. Please check your connection.');
    }
  }

  /// Performs a web search through the authenticated Supabase Edge Function proxy.
  static Future<List<Map<String, dynamic>>> search({
    required String query,
    int count = 5,
    bool needContent = false,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return const [];

    try {
      final response = await _invokeWithAuthRetry(
        kind: 'search',
        body: {
          'kind': 'search',
          'query': cleanQuery.length > 200 ? cleanQuery.substring(0, 200) : cleanQuery,
          'count': count,
          'need_content': needContent,
        },
        timeout: timeout,
      );

      final data = response.data;
      if (data is Map && data['results'] is List) {
        return (data['results'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } on AiLimitReachedException {
      rethrow;
    } catch (e) {
      debugPrint('AiGateway search error: $e');
    }

    return const [];
  }

  /// Fetches filtered health news articles via the authenticated Supabase Edge Function proxy.
  static Future<List<Map<String, dynamic>>> fetchNews({
    String? query,
    int page = 1,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      final response = await _invokeWithAuthRetry(
        kind: 'news_feed',
        body: {
          'kind': 'news_feed',
          if (query != null && query.trim().isNotEmpty)
            'query': query.trim().length > 150 ? query.trim().substring(0, 150) : query.trim(),
          'page': page.clamp(1, 5),
        },
        timeout: timeout,
      );
      final data = response.data;
      if (data is Map && data['articles'] is List) {
        return (data['articles'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('AiGateway fetchNews error: $e');
    }
    return const [];
  }

  /// Caches a verified missing product into Supabase insert-only via the Edge Function proxy.
  static Future<void> cacheProduct({
    required String barcode,
    required String name,
    String brand = '',
    String ingredients = '',
    Duration timeout = const Duration(seconds: 6),
  }) async {
    try {
      await _invokeWithAuthRetry(
        kind: 'cache_product',
        body: {
          'kind': 'cache_product',
          'barcode': barcode,
          'name': name,
          'brand': brand,
          'ingredients': ingredients,
        },
        timeout: timeout,
      );
    } catch (e) {
      debugPrint('AiGateway cacheProduct ignored error: $e');
    }
  }
}
