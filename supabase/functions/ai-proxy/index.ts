import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Expose-Headers": "Retry-After",
};

const ALLOWED_KINDS = new Set([
  "analyze",
  "ocr",
  "chat",
  "alt_lookup",
  "swaps",
  "news",
  "lookup",
  "search",
  "news_feed",
  "cache_product",
]);

const ALLOWED_ROLES = new Set(["system", "user", "assistant"]);
const MAX_BODY_BYTES = 32 * 1024;
const NEWS_CACHE_TTL_MS = 30 * 60 * 1000;
const ENTITLEMENT_TTL_MS = 15 * 60 * 1000;

const TRUSTED_NEWS_DOMAINS = [
  "healthline.com",
  "medicalnewstoday.com",
  "webmd.com",
  "mayoclinic.org",
  "health.harvard.edu",
  "nih.gov",
  "nhs.uk",
  "ewg.org",
  "who.int",
  "nutrition.org",
  "eatright.org",
  "consumerreports.org",
  "eatingwell.com",
  "foodsafetynews.com",
  "sciencedaily.com",
  "mindbodygreen.com",
  "livestrong.com",
  "verywellhealth.com",
  "theconversation.com",
].join(",");

const DEFAULT_HEALTH_QUERIES = [
  '"ultra-processed food" OR "nutrition research" OR "food safety"',
  '"healthy eating" OR "dietary guidelines" OR "food additives"',
  '"skincare ingredients" OR "cosmetic safety" OR "clean eating"',
  '"sugar health effects" OR "processed food dangers" OR "whole food"',
  '"ingredient safety" OR "food labeling" OR "nutrition science"',
];

const newsCache = new Map<string, { ts: number; data: unknown }>();

function jsonResponse(body: unknown, status: number, extraHeaders: Record<string, string> = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json", ...extraHeaders },
  });
}

function isPrivateIp(ip: string): boolean {
  const trimmed = ip.trim();
  if (!trimmed || trimmed === "unknown") return true;
  if (trimmed === "::1" || trimmed.startsWith("fe80:") || trimmed.startsWith("fc") || trimmed.startsWith("fd")) {
    return true;
  }
  if (trimmed.startsWith("10.") || trimmed.startsWith("127.") || trimmed.startsWith("192.168.")) {
    return true;
  }
  const m = /^172\.(\d+)\./.exec(trimmed);
  if (m) {
    const oct = Number(m[1]);
    if (oct >= 16 && oct <= 31) return true;
  }
  return false;
}

function extractClientIp(req: Request): string {
  const cfIp = req.headers.get("cf-connecting-ip")?.trim();
  if (cfIp) return cfIp;

  const realIp = req.headers.get("x-real-ip")?.trim();
  if (realIp) return realIp;

  const xff = req.headers.get("x-forwarded-for");
  if (xff) {
    const parts = xff.split(",").map((s) => s.trim()).filter(Boolean);
    for (let i = parts.length - 1; i >= 0; i--) {
      if (!isPrivateIp(parts[i])) return parts[i];
    }
    if (parts.length > 0) return parts[parts.length - 1];
  }
  return "unknown";
}

async function hashIp(ip: string, salt: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(`${salt}:${ip}`),
  );
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

async function resolveServerProStatus(
  supabase: ReturnType<typeof createClient>,
  userId: string,
  rcSecret: string,
): Promise<{ rcConfigured: boolean; isPro: boolean }> {
  if (!rcSecret) {
    return { rcConfigured: false, isPro: false };
  }

  try {
    const { data: cached } = await supabase
      .from("user_entitlements")
      .select("is_pro, checked_at")
      .eq("user_id", userId)
      .maybeSingle();

    if (cached?.checked_at) {
      const ageMs = Date.now() - Date.parse(cached.checked_at);
      if (!Number.isNaN(ageMs) && ageMs < ENTITLEMENT_TTL_MS) {
        return { rcConfigured: true, isPro: cached.is_pro === true };
      }
    }

    const rcRes = await fetch(
      `https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(userId)}`,
      {
        headers: {
          "Authorization": `Bearer ${rcSecret}`,
          "Accept": "application/json",
        },
      },
    );

    let isPro = false;
    if (rcRes.ok) {
      const rcData = await rcRes.json();
      const entitlements = rcData?.subscriber?.entitlements ?? {};
      const now = Date.now();
      for (const key of ["pro", "yearly", "master"]) {
        const ent = entitlements[key];
        if (ent && (ent.expires_date === null || Date.parse(ent.expires_date) > now)) {
          isPro = true;
          break;
        }
      }
    }

    await supabase.from("user_entitlements").upsert({
      user_id: userId,
      is_pro: isPro,
      checked_at: new Date().toISOString(),
    });

    return { rcConfigured: true, isPro };
  } catch (err) {
    console.error("ai-proxy: RevenueCat check error", err);
    return { rcConfigured: true, isPro: false };
  }
}

interface RateLimitSpec {
  userBurst: number;
  userDaily: number;
  ipBurst: number;
  ipDaily: number;
}

function getRateLimitSpec(kind: string, rcConfigured: boolean, isPro: boolean): RateLimitSpec {
  switch (kind) {
    case "analyze":
      return {
        userBurst: 6,
        userDaily: rcConfigured ? (isPro ? 80 : 25) : 40,
        ipBurst: 15,
        ipDaily: 120,
      };
    case "ocr":
      return {
        userBurst: 4,
        userDaily: rcConfigured ? (isPro ? 40 : 15) : 15,
        ipBurst: 10,
        ipDaily: 60,
      };
    case "chat":
      return {
        userBurst: 5,
        userDaily: rcConfigured ? (isPro ? 120 : 5) : 25,
        ipBurst: 15,
        ipDaily: 80,
      };
    case "alt_lookup":
    case "swaps":
      return {
        userBurst: 4,
        userDaily: rcConfigured ? (isPro ? 40 : 10) : 20,
        ipBurst: 10,
        ipDaily: 60,
      };
    case "lookup":
      return {
        userBurst: 6,
        userDaily: rcConfigured ? (isPro ? 40 : 15) : 15,
        ipBurst: 15,
        ipDaily: 80,
      };
    case "search":
      return {
        userBurst: 6,
        userDaily: rcConfigured ? (isPro ? 60 : 25) : 25,
        ipBurst: 15,
        ipDaily: 100,
      };
    case "news":
      return {
        userBurst: 3,
        userDaily: rcConfigured ? (isPro ? 15 : 6) : 6,
        ipBurst: 10,
        ipDaily: 30,
      };
    case "news_feed":
      return {
        userBurst: 4,
        userDaily: rcConfigured ? (isPro ? 30 : 15) : 15,
        ipBurst: 15,
        ipDaily: 60,
      };
    case "cache_product":
      return {
        userBurst: 3,
        userDaily: rcConfigured ? (isPro ? 30 : 15) : 15,
        ipBurst: 10,
        ipDaily: 30,
      };
    default:
      return { userBurst: 3, userDaily: 10, ipBurst: 10, ipDaily: 30 };
  }
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return jsonResponse({ error: "Missing authorization header" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    if (!supabaseUrl || !supabaseServiceKey) {
      return jsonResponse({ error: "Server configuration error" }, 500);
    }

    const rawText = await req.text();
    const rawBytes = new TextEncoder().encode(rawText).length;
    if (rawBytes > MAX_BODY_BYTES) {
      return jsonResponse({ error: "Payload too large" }, 413);
    }

    let body: Record<string, unknown>;
    try {
      body = JSON.parse(rawText);
    } catch {
      return jsonResponse({ error: "Malformed JSON payload" }, 400);
    }

    if (!body || typeof body !== "object" || Array.isArray(body)) {
      return jsonResponse({ error: "Invalid request payload" }, 400);
    }

    const kind = typeof body.kind === "string" ? body.kind.trim() : "";
    if (!ALLOWED_KINDS.has(kind)) {
      return jsonResponse({ error: "Unsupported request kind" }, 400);
    }

    if (kind === "news_feed" && rawBytes > 4096) {
      return jsonResponse({ error: "Payload too large" }, 413);
    }
    if (kind === "cache_product" && rawBytes > 8192) {
      return jsonResponse({ error: "Payload too large" }, 413);
    }

    const supabase = createClient(supabaseUrl, supabaseServiceKey);
    const token = authHeader.slice(7).trim();
    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser(token);

    if (userError || !user) {
      return jsonResponse({ error: "Invalid user session" }, 401);
    }

    // Validate payloads strictly per kind BEFORE consuming quota or calling upstream APIs
    if (kind === "search") {
      const q = typeof body.query === "string" ? body.query.trim() : "";
      if (!q || q.length > 200) {
        return jsonResponse({ error: "Invalid search query" }, 400);
      }
    } else if (kind === "news_feed") {
      if (body.query !== undefined && body.query !== null) {
        if (typeof body.query !== "string" || body.query.trim().length > 150) {
          return jsonResponse({ error: "Invalid news query" }, 400);
        }
      }
      if (body.page !== undefined) {
        const p = Number(body.page);
        if (!Number.isInteger(p) || p < 1 || p > 5) {
          return jsonResponse({ error: "Invalid page parameter" }, 400);
        }
      }
    } else if (kind === "cache_product") {
      const barcode = typeof body.barcode === "string" ? body.barcode.trim() : "";
      const name = typeof body.name === "string" ? body.name.trim() : "";
      if (!/^[0-9]{8,14}$/.test(barcode) || name.length < 3 || name.length > 180) {
        return jsonResponse({ error: "Invalid product cache payload" }, 400);
      }
    } else {
      const messages = body.messages;
      if (!Array.isArray(messages) || messages.length === 0 || messages.length > 12) {
        return jsonResponse({ error: "Invalid messages payload" }, 400);
      }
      let totalChars = 0;
      const maxChars = kind === "chat" ? 8000 : 12000;
      for (const msg of messages) {
        if (!msg || typeof msg !== "object" || Array.isArray(msg)) {
          return jsonResponse({ error: "Invalid message object" }, 400);
        }
        const m = msg as Record<string, unknown>;
        if (typeof m.role !== "string" || !ALLOWED_ROLES.has(m.role) || typeof m.content !== "string") {
          return jsonResponse({ error: "Invalid message fields" }, 400);
        }
        totalChars += m.content.length;
        if (totalChars > maxChars) {
          return jsonResponse({ error: "Prompt exceeds character limit" }, 400);
        }
      }
    }

    const rateSalt = Deno.env.get("RATE_LIMIT_SALT") ?? "yuck-default-salt-v1";
    const ipHash = await hashIp(extractClientIp(req), rateSalt);

    const rcSecret = Deno.env.get("REVENUECAT_SECRET_KEY") ?? "";
    const { rcConfigured, isPro } = await resolveServerProStatus(supabase, user.id, rcSecret);
    const limitSpec = getRateLimitSpec(kind, rcConfigured, isPro);

    const { data: quotaRes, error: quotaErr } = await supabase.rpc("consume_ai_quota", {
      p_user_id: user.id,
      p_ip_hash: ipHash,
      p_kind: kind,
      p_user_burst_limit: limitSpec.userBurst,
      p_user_daily_limit: limitSpec.userDaily,
      p_ip_burst_limit: limitSpec.ipBurst,
      p_ip_daily_limit: limitSpec.ipDaily,
    });

    if (quotaErr || !quotaRes) {
      console.error("ai-proxy: consume_ai_quota error", quotaErr);
      return jsonResponse({ error: "Quota check failed" }, 500);
    }

    if (quotaRes.allowed !== true) {
      const retryAfter = Number(quotaRes.retry_after ?? 60);
      return jsonResponse(
        {
          error: "limit_reached",
          kind,
          reason: quotaRes.reason ?? "rate_limited",
          retry_after: retryAfter,
        },
        429,
        { "Retry-After": String(retryAfter) },
      );
    }

    if (kind === "cache_product") {
      const barcode = (body.barcode as string).trim();
      const name = (body.name as string).trim();
      const brand = typeof body.brand === "string" ? body.brand.trim().slice(0, 120) : "";
      const ingredients = typeof body.ingredients === "string" ? body.ingredients.trim().slice(0, 4000) : "";

      const { data: inserted, error: insertErr } = await supabase.rpc("insert_product_if_missing", {
        p_barcode: barcode,
        p_name: name,
        p_brand: brand,
        p_ingredients: ingredients,
      });
      if (insertErr) {
        console.error("ai-proxy: insert_product_if_missing error", insertErr);
        return jsonResponse({ error: "Unable to cache product" }, 500);
      }
      return jsonResponse({ ok: true, inserted: inserted === true }, 200);
    }

    if (kind === "news_feed") {
      const newsApiKey = Deno.env.get("NEWS_API_KEY") ?? "";
      if (!newsApiKey) {
        return jsonResponse({ articles: [], source: "fallback" }, 200);
      }
      const page = typeof body.page === "number" ? body.page : 1;
      const queryInput = typeof body.query === "string" && body.query.trim().length > 0
        ? body.query.trim()
        : DEFAULT_HEALTH_QUERIES[Math.floor(Date.now() / 60000) % DEFAULT_HEALTH_QUERIES.length];

      const cacheKey = `${queryInput}|${page}`;
      const hit = newsCache.get(cacheKey);
      if (hit && Date.now() - hit.ts < NEWS_CACHE_TTL_MS) {
        return jsonResponse(hit.data, 200);
      }

      const url = new URL("https://newsapi.org/v2/everything");
      url.searchParams.set("q", queryInput);
      url.searchParams.set("domains", TRUSTED_NEWS_DOMAINS);
      url.searchParams.set("language", "en");
      url.searchParams.set("sortBy", "relevancy");
      url.searchParams.set("pageSize", "20");
      url.searchParams.set("page", String(page));

      const newsRes = await fetch(url.toString(), {
        headers: { "X-Api-Key": newsApiKey },
      });

      if (!newsRes.ok) {
        console.error("ai-proxy: NewsAPI upstream error status", newsRes.status);
        return jsonResponse({ articles: [], source: "fallback" }, 200);
      }

      const newsData = await newsRes.json();
      const payload = { articles: Array.isArray(newsData?.articles) ? newsData.articles : [], source: "newsapi" };
      newsCache.set(cacheKey, { ts: Date.now(), data: payload });
      if (newsCache.size > 50) {
        const firstKey = newsCache.keys().next().value;
        if (firstKey) newsCache.delete(firstKey);
      }
      return jsonResponse(payload, 200);
    }

    const deepseekKey = Deno.env.get("DEEPSEEK_API_KEY") ?? "";
    if (!deepseekKey) {
      return jsonResponse({ error: "AI service not configured" }, 500);
    }

    if (kind === "search") {
      const q = (body.query as string).trim().slice(0, 128);
      const count = typeof body.count === "number" ? Math.min(Math.max(Math.trunc(body.count), 1), 8) : 5;
      const needContent = body.need_content === true;

      const dsSearchResponse = await fetch("https://api.deepseek.com/v1/tools/search", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${deepseekKey}`,
        },
        body: JSON.stringify({
          query: q,
          count,
          need_content: needContent,
        }),
      });

      if (!dsSearchResponse.ok) {
        console.error("ai-proxy: DeepSeek Search upstream status", dsSearchResponse.status);
        return jsonResponse({ error: "Upstream search service error" }, 502);
      }

      const dsData = await dsSearchResponse.json();
      return jsonResponse(dsData, 200);
    }

    const sanitizedMessages = (body.messages as Array<{ role: string; content: string }>).map((m) => ({
      role: m.role,
      content: m.content,
    }));
    const temperature = kind === "chat" ? 0.7 : 0.2;
    const maxTokens = kind === "chat" ? 450 : (kind === "ocr" ? 1000 : 1200);

    const dsResponse = await fetch("https://api.deepseek.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Bearer ${deepseekKey}`,
      },
      body: JSON.stringify({
        model: "deepseek-chat",
        messages: sanitizedMessages,
        temperature,
        max_tokens: maxTokens,
      }),
    });

    if (!dsResponse.ok) {
      console.error("ai-proxy: DeepSeek completions upstream status", dsResponse.status);
      return jsonResponse({ error: "Upstream AI service error" }, 502);
    }

    const dsData = await dsResponse.json();
    return jsonResponse(dsData, 200);
  } catch (err) {
    console.error("ai-proxy: internal error", err);
    return jsonResponse({ error: "Internal server error" }, 500);
  }
});
