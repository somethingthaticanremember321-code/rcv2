-- Migration: 20261128_security_and_rate_limits.sql
-- Non-destructive RLS lockdown + multi-layer rate-limiting & entitlement cache.

-- 1. Block all client writes on public.products using RESTRICTIVE policies
-- (AND'd with permissive policies; service_role bypasses RLS).
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'products' AND policyname = 'Deny client insert'
  ) THEN
    CREATE POLICY "Deny client insert" ON public.products
      AS RESTRICTIVE FOR INSERT TO public WITH CHECK (false);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'products' AND policyname = 'Deny client update'
  ) THEN
    CREATE POLICY "Deny client update" ON public.products
      AS RESTRICTIVE FOR UPDATE TO public USING (false) WITH CHECK (false);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'products' AND policyname = 'Deny client delete'
  ) THEN
    CREATE POLICY "Deny client delete" ON public.products
      AS RESTRICTIVE FOR DELETE TO public USING (false);
  END IF;
END $$;

-- 2. Private rate-limiting & entitlement cache tables (RLS enabled, 0 client policies => service_role only)
CREATE TABLE IF NOT EXISTS public.ai_rate_burst (
  user_id uuid NOT NULL,
  kind text NOT NULL,
  bucket_start timestamptz NOT NULL,
  count int NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, kind, bucket_start)
);
ALTER TABLE public.ai_rate_burst ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.ai_ip_usage (
  ip_hash text NOT NULL,
  kind text NOT NULL,
  window_type text NOT NULL,
  bucket_key text NOT NULL,
  count int NOT NULL DEFAULT 0,
  PRIMARY KEY (ip_hash, kind, window_type, bucket_key)
);
ALTER TABLE public.ai_ip_usage ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.user_entitlements (
  user_id uuid PRIMARY KEY,
  is_pro boolean NOT NULL DEFAULT false,
  checked_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.user_entitlements ENABLE ROW LEVEL SECURITY;

-- 3. Atomic savepoint-protected multi-bucket quota consumer
CREATE OR REPLACE FUNCTION public.consume_ai_quota(
  p_user_id uuid,
  p_ip_hash text,
  p_kind text,
  p_user_burst_limit int,
  p_user_daily_limit int,
  p_ip_burst_limit int,
  p_ip_daily_limit int
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_now timestamptz := now();
  v_min_bucket timestamptz := date_trunc('minute', v_now);
  v_min_key text := to_char(v_min_bucket AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI');
  v_day_date date := (v_now AT TIME ZONE 'UTC')::date;
  v_day_key text := to_char(v_day_date, 'YYYY-MM-DD');
  v_sec_left int := GREATEST(1, 60 - EXTRACT(SECOND FROM v_now)::int);
  v_day_sec_left int := GREATEST(60, EXTRACT(EPOCH FROM ((date_trunc('day', v_now AT TIME ZONE 'UTC') + interval '1 day') - (v_now AT TIME ZONE 'UTC')))::int);
  v_count int;
  v_user_daily int;
BEGIN
  BEGIN
    -- 1) Per-user 1-minute burst
    INSERT INTO public.ai_rate_burst (user_id, kind, bucket_start, count)
    VALUES (p_user_id, p_kind, v_min_bucket, 1)
    ON CONFLICT (user_id, kind, bucket_start) DO UPDATE
      SET count = public.ai_rate_burst.count + 1
      WHERE public.ai_rate_burst.count < p_user_burst_limit
    RETURNING count INTO v_count;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'user_burst' USING ERRCODE = 'P0001';
    END IF;

    -- 2) Per-IP 1-minute burst
    INSERT INTO public.ai_ip_usage (ip_hash, kind, window_type, bucket_key, count)
    VALUES (p_ip_hash, p_kind, 'min', v_min_key, 1)
    ON CONFLICT (ip_hash, kind, window_type, bucket_key) DO UPDATE
      SET count = public.ai_ip_usage.count + 1
      WHERE public.ai_ip_usage.count < p_ip_burst_limit
    RETURNING count INTO v_count;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'ip_burst' USING ERRCODE = 'P0001';
    END IF;

    -- 3) Per-IP daily cap
    INSERT INTO public.ai_ip_usage (ip_hash, kind, window_type, bucket_key, count)
    VALUES (p_ip_hash, p_kind, 'day', v_day_key, 1)
    ON CONFLICT (ip_hash, kind, window_type, bucket_key) DO UPDATE
      SET count = public.ai_ip_usage.count + 1
      WHERE public.ai_ip_usage.count < p_ip_daily_limit
    RETURNING count INTO v_count;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'ip_daily' USING ERRCODE = 'P0001';
    END IF;

    -- 4) Per-user daily cap
    INSERT INTO public.ai_usage (user_id, day, kind, count)
    VALUES (p_user_id, v_day_date, p_kind, 1)
    ON CONFLICT (user_id, day, kind) DO UPDATE
      SET count = public.ai_usage.count + 1
      WHERE public.ai_usage.count < p_user_daily_limit
    RETURNING count INTO v_user_daily;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'user_daily' USING ERRCODE = 'P0001';
    END IF;
  EXCEPTION
    WHEN SQLSTATE 'P0001' THEN
      RETURN jsonb_build_object(
        'allowed', false,
        'reason', SQLERRM,
        'retry_after', CASE
          WHEN SQLERRM IN ('user_burst', 'ip_burst') THEN v_sec_left
          ELSE v_day_sec_left
        END
      );
  END;

  RETURN jsonb_build_object(
    'allowed', true,
    'user_daily_count', v_user_daily
  );
END;
$$;

REVOKE ALL ON FUNCTION public.consume_ai_quota(uuid, text, text, int, int, int, int) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.consume_ai_quota(uuid, text, text, int, int, int, int) TO service_role;

-- 4. Insert-only helper for verified new products (existing rows remain immutable)
CREATE OR REPLACE FUNCTION public.insert_product_if_missing(
  p_barcode text,
  p_name text,
  p_brand text,
  p_ingredients text
) RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_barcode text := trim(coalesce(p_barcode, ''));
  v_name text := trim(coalesce(p_name, ''));
  v_brand text := left(trim(coalesce(p_brand, '')), 120);
  v_ingredients text := left(trim(coalesce(p_ingredients, '')), 4000);
BEGIN
  IF v_barcode !~ '^[0-9]{8,14}$' THEN
    RETURN false;
  END IF;
  IF length(v_name) < 3 OR length(v_name) > 180 THEN
    RETURN false;
  END IF;

  INSERT INTO public.products (barcode, name, brand, ingredients)
  VALUES (v_barcode, left(v_name, 180), v_brand, v_ingredients)
  ON CONFLICT (barcode) DO NOTHING;

  RETURN FOUND;
END;
$$;

REVOKE ALL ON FUNCTION public.insert_product_if_missing(text, text, text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.insert_product_if_missing(text, text, text, text) TO service_role;
