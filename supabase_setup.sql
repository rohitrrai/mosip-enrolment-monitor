-- ══════════════════════════════════════════════════════════════
-- MOSIP Registration Tracker — Supabase Database Setup
-- Paste this entire script into: Supabase → SQL Editor → Run
-- ══════════════════════════════════════════════════════════════

-- ─── TABLES ───────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS countries (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  flag          TEXT DEFAULT '🌐',
  iso_code      TEXT,
  active        BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS categories (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  description   TEXT DEFAULT '',
  color         TEXT DEFAULT '#1a51a3',
  icon          TEXT DEFAULT '📊',
  active        BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS periods (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  label         TEXT NOT NULL UNIQUE,
  period_order  INTEGER NOT NULL,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS registration_data (
  id          UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  country_id  UUID REFERENCES countries(id)  ON DELETE CASCADE,
  category_id UUID REFERENCES categories(id) ON DELETE CASCADE,
  period_id   UUID REFERENCES periods(id)    ON DELETE CASCADE,
  value       BIGINT DEFAULT 0,
  notes       TEXT DEFAULT '',
  updated_at  TIMESTAMPTZ DEFAULT NOW(),
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(country_id, category_id, period_id)
);

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS set_updated_at ON registration_data;
CREATE TRIGGER set_updated_at
  BEFORE UPDATE ON registration_data
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ─── ROW LEVEL SECURITY ───────────────────────────────────────

ALTER TABLE countries          ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories         ENABLE ROW LEVEL SECURITY;
ALTER TABLE periods            ENABLE ROW LEVEL SECURITY;
ALTER TABLE registration_data  ENABLE ROW LEVEL SECURITY;

-- Public read (dashboard can read without login)
CREATE POLICY "Public read countries"  ON countries         FOR SELECT USING (true);
CREATE POLICY "Public read categories" ON categories        FOR SELECT USING (true);
CREATE POLICY "Public read periods"    ON periods           FOR SELECT USING (true);
CREATE POLICY "Public read data"       ON registration_data FOR SELECT USING (true);

-- Authenticated write (only logged-in admins can modify)
CREATE POLICY "Admin all countries"  ON countries         FOR ALL USING (auth.role() = 'authenticated') WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Admin all categories" ON categories        FOR ALL USING (auth.role() = 'authenticated') WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Admin all periods"    ON periods           FOR ALL USING (auth.role() = 'authenticated') WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Admin all data"       ON registration_data FOR ALL USING (auth.role() = 'authenticated') WITH CHECK (auth.role() = 'authenticated');

-- ─── SEED: COUNTRIES ──────────────────────────────────────────

INSERT INTO countries (name, flag, iso_code, display_order) VALUES
  ('Philippines',           '🇵🇭', '608', 1),
  ('Morocco',               '🇲🇦', '504', 2),
  ('Ethiopia',              '🇪🇹', '231', 3),
  ('Uganda',                '🇺🇬', '800', 4),
  ('Togo',                  '🇹🇬', '768', 5),
  ('Sao Tome and Principe', '🇸🇹', '678', 6),
  ('Tonga',                 '🇹🇴', '776', 7)
ON CONFLICT (name) DO NOTHING;

-- ─── SEED: CATEGORIES ─────────────────────────────────────────

INSERT INTO categories (name, description, color, icon, display_order) VALUES
  ('UIN Registered',           'Cumulative Unique Identification Numbers', '#1a51a3', '🪪', 1),
  ('Physical Cards Generated', 'Physical ID cards printed and issued',     '#048654', '💳', 2),
  ('Cards Auth',               'E-KYC and Biometric authentication events','#f48020', '🔐', 3),
  ('Relying Parties',          'Active relying party integrations',         '#d44145', '🏢', 4)
ON CONFLICT (name) DO NOTHING;

-- ─── SEED: PERIODS ────────────────────────────────────────────

INSERT INTO periods (label, period_order) VALUES
  ('Sept 2025',  1),
  ('Nov 2025',   2),
  ('Jan 2026',   3),
  ('April 2026', 4)
ON CONFLICT (label) DO NOTHING;

-- ─── SEED: REGISTRATION DATA (UIN only) ───────────────────────

INSERT INTO registration_data (country_id, category_id, period_id, value)
SELECT c.id, cat.id, p.id, v.val
FROM (VALUES
  ('Philippines', 'UIN Registered', 'Sept 2025',  93700089),
  ('Philippines', 'UIN Registered', 'Nov 2025',   94122289),
  ('Philippines', 'UIN Registered', 'Jan 2026',   94122289),
  ('Philippines', 'UIN Registered', 'April 2026', 94122289),
  ('Morocco',     'UIN Registered', 'Sept 2025',  26347802),
  ('Morocco',     'UIN Registered', 'Nov 2025',   26347802),
  ('Morocco',     'UIN Registered', 'Jan 2026',   26347802),
  ('Morocco',     'UIN Registered', 'April 2026', 26347802),
  ('Ethiopia',    'UIN Registered', 'Sept 2025',  23834549),
  ('Ethiopia',    'UIN Registered', 'Nov 2025',   28271276),
  ('Ethiopia',    'UIN Registered', 'Jan 2026',   32473102),
  ('Ethiopia',    'UIN Registered', 'April 2026', 40215122),
  ('Uganda',      'UIN Registered', 'Sept 2025',  12500000),
  ('Uganda',      'UIN Registered', 'Nov 2025',   12500000),
  ('Uganda',      'UIN Registered', 'Jan 2026',   28000000),
  ('Uganda',      'UIN Registered', 'April 2026', 29000000),
  ('Togo',        'UIN Registered', 'Sept 2025',   1000000),
  ('Togo',        'UIN Registered', 'Nov 2025',    2500000),
  ('Togo',        'UIN Registered', 'Jan 2026',    3000000),
  ('Togo',        'UIN Registered', 'April 2026',  4000000)
) AS v(country_name, cat_name, period_label, val)
JOIN countries c   ON c.name  = v.country_name
JOIN categories cat ON cat.name = v.cat_name
JOIN periods p     ON p.label  = v.period_label
ON CONFLICT (country_id, category_id, period_id)
DO UPDATE SET value = EXCLUDED.value;

-- ══════════════════════════════════════════════════════════════
-- DONE. Your database is ready.
-- Next: go to Authentication → Users → Add user to create your admin login.
-- ══════════════════════════════════════════════════════════════
