-- Migration: 20261007_ai_usage.sql
CREATE TABLE IF NOT EXISTS public.ai_usage (
  user_id uuid NOT NULL,
  day date NOT NULL DEFAULT current_date,
  kind text NOT NULL,
  count int NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, day, kind)
);

ALTER TABLE public.ai_usage ENABLE ROW LEVEL SECURITY;
-- No client policies: only edge functions using service role key can access or modify ai_usage.
