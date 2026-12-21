-- Run this in Supabase Dashboard -> SQL Editor to enable 24/7 In-App APK Updates
CREATE TABLE IF NOT EXISTS public.app_releases (
  id BIGSERIAL PRIMARY KEY,
  version_code INTEGER NOT NULL,
  version_name TEXT NOT NULL,
  apk_url TEXT NOT NULL,
  release_notes TEXT,
  is_mandatory BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Grant read access to the mobile app (anon & authenticated) and write access to service_role
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT SELECT ON public.app_releases TO anon, authenticated;
GRANT ALL ON public.app_releases TO service_role;
GRANT USAGE, SELECT ON SEQUENCE public.app_releases_id_seq TO service_role;

-- Allow the mobile app (anon key) to read the latest APK release
ALTER TABLE public.app_releases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read app_releases" ON public.app_releases;
CREATE POLICY "Allow public read app_releases"
  ON public.app_releases
  FOR SELECT
  USING (true);

-- Dynamic API Base URL config so mobile apps auto-discover backend URLs 24/7
CREATE TABLE IF NOT EXISTS public.app_config (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

GRANT SELECT ON public.app_config TO anon, authenticated;
GRANT ALL ON public.app_config TO service_role;

ALTER TABLE public.app_config ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read app_config" ON public.app_config;
CREATE POLICY "Allow public read app_config"
  ON public.app_config
  FOR SELECT
  USING (true);
