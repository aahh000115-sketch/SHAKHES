-- SHAKHES v0.1 | PostgreSQL
-- Initial vehicle profile: Toyota Avalon 2015 / 2GR-FE
-- Note: technical specifications and OEM procedures must be verified against
-- the exact VIN/market and licensed Toyota service information before production.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE vehicle_makes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name_ar TEXT NOT NULL,
  name_en TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE
);

CREATE TABLE vehicle_models (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  make_id UUID NOT NULL REFERENCES vehicle_makes(id),
  name_ar TEXT NOT NULL,
  name_en TEXT NOT NULL,
  slug TEXT NOT NULL,
  UNIQUE(make_id, slug)
);

CREATE TABLE vehicle_generations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  model_id UUID NOT NULL REFERENCES vehicle_models(id),
  generation_name TEXT,
  year_from SMALLINT NOT NULL,
  year_to SMALLINT NOT NULL,
  market_code TEXT,
  CHECK (year_to >= year_from)
);

CREATE TABLE engines (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  engine_code TEXT NOT NULL,
  displacement_l NUMERIC(3,1),
  cylinder_count SMALLINT,
  configuration TEXT,
  fuel_type TEXT,
  UNIQUE(engine_code, displacement_l)
);

CREATE TABLE vehicle_configurations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  generation_id UUID NOT NULL REFERENCES vehicle_generations(id),
  engine_id UUID NOT NULL REFERENCES engines(id),
  model_year SMALLINT NOT NULL,
  trim_name TEXT,
  transmission TEXT,
  drivetrain TEXT,
  market_code TEXT NOT NULL DEFAULT 'SA',
  vin_pattern TEXT,
  verified BOOLEAN NOT NULL DEFAULT FALSE,
  source_note TEXT,
  UNIQUE(generation_id, engine_id, model_year, trim_name, market_code)
);

CREATE TABLE diagnostic_modules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_prefix TEXT NOT NULL UNIQUE,
  name_en TEXT NOT NULL,
  name_ar TEXT NOT NULL
);

CREATE TABLE dtc_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT NOT NULL,
  module_id UUID REFERENCES diagnostic_modules(id),
  description_en TEXT NOT NULL,
  description_ar TEXT,
  code_type TEXT NOT NULL CHECK (code_type IN ('generic','manufacturer_specific')),
  applicability_note TEXT,
  UNIQUE(code, module_id)
);

CREATE TABLE fault_cases (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  configuration_id UUID REFERENCES vehicle_configurations(id),
  title_ar TEXT NOT NULL,
  title_en TEXT,
  system_category TEXT NOT NULL CHECK (
    system_category IN ('engine','transmission','brakes','srs','electrical','cooling','fuel','body','other')
  ),
  severity TEXT NOT NULL CHECK (severity IN ('low','moderate','high','critical')),
  summary_ar TEXT NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  reviewed_by TEXT,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE fault_case_codes (
  fault_case_id UUID NOT NULL REFERENCES fault_cases(id) ON DELETE CASCADE,
  dtc_id UUID NOT NULL REFERENCES dtc_codes(id),
  relationship TEXT NOT NULL DEFAULT 'associated',
  PRIMARY KEY (fault_case_id, dtc_id)
);

CREATE TABLE symptoms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  symptom_key TEXT NOT NULL UNIQUE,
  name_ar TEXT NOT NULL,
  name_en TEXT,
  description_ar TEXT
);

CREATE TABLE fault_case_symptoms (
  fault_case_id UUID NOT NULL REFERENCES fault_cases(id) ON DELETE CASCADE,
  symptom_id UUID NOT NULL REFERENCES symptoms(id),
  evidence_weight NUMERIC(4,3) NOT NULL DEFAULT 0.5 CHECK (evidence_weight BETWEEN 0 AND 1),
  required_condition TEXT,
  PRIMARY KEY (fault_case_id, symptom_id)
);

CREATE TABLE diagnostic_tests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  fault_case_id UUID REFERENCES fault_cases(id) ON DELETE CASCADE,
  test_key TEXT NOT NULL UNIQUE,
  name_ar TEXT NOT NULL,
  purpose_ar TEXT NOT NULL,
  procedure_ar TEXT NOT NULL,
  expected_result_ar TEXT,
  safety_level TEXT NOT NULL CHECK (safety_level IN ('user_safe','technician_only','specialist_only')),
  requires_oem_reference BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE knowledge_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_type TEXT NOT NULL CHECK (
    source_type IN ('oem_manual','oem_wiring','oem_tsb','obd_standard','technical_bulletin','validated_dataset','other')
  ),
  publisher TEXT NOT NULL,
  title TEXT NOT NULL,
  document_reference TEXT,
  market_code TEXT,
  model_year_from SMALLINT,
  model_year_to SMALLINT,
  license_status TEXT NOT NULL DEFAULT 'needs_review'
    CHECK (license_status IN ('approved','restricted','needs_review','public')),
  accessed_at TIMESTAMPTZ,
  notes TEXT
);

CREATE TABLE evidence_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  fault_case_id UUID REFERENCES fault_cases(id) ON DELETE CASCADE,
  test_id UUID REFERENCES diagnostic_tests(id) ON DELETE SET NULL,
  source_id UUID REFERENCES knowledge_sources(id),
  evidence_type TEXT NOT NULL CHECK (
    evidence_type IN ('dtc','live_data','measurement','symptom','visual','audio','oem_procedure')
  ),
  statement_ar TEXT NOT NULL,
  supports BOOLEAN NOT NULL DEFAULT TRUE,
  verification_status TEXT NOT NULL DEFAULT 'unverified'
    CHECK (verification_status IN ('verified','reviewed','unverified','rejected')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE,
  phone TEXT UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE user_vehicles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  configuration_id UUID NOT NULL REFERENCES vehicle_configurations(id),
  vin TEXT,
  odometer_km INTEGER,
  nickname TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE diagnostic_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_vehicle_id UUID NOT NULL REFERENCES user_vehicles(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'collecting'
    CHECK (status IN ('collecting','analyzing','needs_more_data','completed','cancelled')),
  user_description TEXT,
  engine_temperature_c NUMERIC(5,2),
  engine_running BOOLEAN,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE session_dtcs (
  session_id UUID NOT NULL REFERENCES diagnostic_sessions(id) ON DELETE CASCADE,
  dtc_id UUID NOT NULL REFERENCES dtc_codes(id),
  dtc_status TEXT NOT NULL CHECK (dtc_status IN ('active','pending','history','permanent','unknown')),
  freeze_frame JSONB,
  PRIMARY KEY (session_id, dtc_id, dtc_status)
);

CREATE TABLE session_observations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id UUID NOT NULL REFERENCES diagnostic_sessions(id) ON DELETE CASCADE,
  observation_type TEXT NOT NULL CHECK (
    observation_type IN ('symptom','live_data','audio','image','measurement','user_answer')
  ),
  observation_key TEXT,
  value JSONB NOT NULL,
  captured_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE diagnostic_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id UUID NOT NULL UNIQUE REFERENCES diagnostic_sessions(id) ON DELETE CASCADE,
  overall_status TEXT NOT NULL CHECK (
    overall_status IN ('insufficient_data','possible_faults','confirmed_fault','urgent_inspection')
  ),
  safety_message_ar TEXT,
  summary_ar TEXT NOT NULL,
  generated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE report_candidates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  report_id UUID NOT NULL REFERENCES diagnostic_reports(id) ON DELETE CASCADE,
  fault_case_id UUID REFERENCES fault_cases(id),
  candidate_title_ar TEXT NOT NULL,
  evidence_summary_ar TEXT NOT NULL,
  confidence_band TEXT NOT NULL CHECK (confidence_band IN ('low','medium','high')),
  confirmation_required BOOLEAN NOT NULL DEFAULT TRUE,
  rank_order SMALLINT NOT NULL
);

CREATE TABLE report_recommended_tests (
  report_candidate_id UUID NOT NULL REFERENCES report_candidates(id) ON DELETE CASCADE,
  test_id UUID NOT NULL REFERENCES diagnostic_tests(id),
  priority SMALLINT NOT NULL DEFAULT 1,
  PRIMARY KEY (report_candidate_id, test_id)
);

CREATE INDEX idx_dtc_codes_code ON dtc_codes(code);
CREATE INDEX idx_fault_cases_category ON fault_cases(system_category);
CREATE INDEX idx_sessions_vehicle ON diagnostic_sessions(user_vehicle_id, created_at DESC);
CREATE INDEX idx_observations_session ON session_observations(session_id, captured_at);
CREATE INDEX idx_evidence_source ON evidence_items(source_id);

-- Seed data: initial catalog only; no OEM-specific procedure values are fabricated.
INSERT INTO vehicle_makes(name_ar, name_en, slug)
VALUES ('تويوتا','Toyota','toyota'), ('لكزس','Lexus','lexus')
ON CONFLICT (slug) DO NOTHING;

INSERT INTO vehicle_models(make_id, name_ar, name_en, slug)
SELECT id, 'أفالون', 'Avalon', 'avalon' FROM vehicle_makes WHERE slug='toyota'
ON CONFLICT (make_id, slug) DO NOTHING;

INSERT INTO vehicle_generations(model_id, generation_name, year_from, year_to, market_code)
SELECT id, '2013–2018', 2013, 2018, 'SA'
FROM vehicle_models WHERE slug='avalon'
ON CONFLICT DO NOTHING;

INSERT INTO engines(engine_code, displacement_l, cylinder_count, configuration, fuel_type)
VALUES ('2GR-FE', 3.5, 6, 'V6', 'gasoline')
ON CONFLICT (engine_code, displacement_l) DO NOTHING;

INSERT INTO vehicle_configurations(generation_id, engine_id, model_year, market_code, verified, source_note)
SELECT g.id, e.id, 2015, 'SA', FALSE,
       'Initial catalog record. Verify exact VIN, market and factory configuration before diagnostic use.'
FROM vehicle_generations g
JOIN vehicle_models m ON m.id=g.model_id
JOIN vehicle_makes mk ON mk.id=m.make_id
JOIN engines e ON e.engine_code='2GR-FE'
WHERE m.slug='avalon' AND mk.slug='toyota' AND g.year_from=2013
ON CONFLICT DO NOTHING;

INSERT INTO diagnostic_modules(code_prefix, name_en, name_ar) VALUES
('P','Powertrain','مجموعة نقل الحركة'),
('B','Body','أنظمة الهيكل والمقصورة'),
('C','Chassis','أنظمة الهيكل والفرامل'),
('U','Network','الاتصالات والشبكات')
ON CONFLICT (code_prefix) DO NOTHING;

-- Generic DTC description is deliberately conservative; validate manufacturer-specific
-- wording and vehicle applicability with OEM service information.
INSERT INTO dtc_codes(code, module_id, description_en, description_ar, code_type, applicability_note)
SELECT 'P0335', id, 'Crankshaft Position Sensor A Circuit',
       'خلل في دائرة حساس موضع عمود الكرنك A', 'generic',
       'Confirm exact Toyota diagnostic procedure and circuit details for VIN/market.'
FROM diagnostic_modules WHERE code_prefix='P'
ON CONFLICT DO NOTHING;

INSERT INTO symptoms(symptom_key, name_ar, name_en) VALUES
('hard_start','صعوبة التشغيل','Hard starting'),
('stalling','انطفاء المحرك','Engine stalling'),
('rough_idle','اهتزاز أو عدم انتظام الخمول','Rough idle'),
('no_start','المحرك لا يعمل','No start'),
('rpm_signal_missing','غياب أو اضطراب قراءة RPM','Missing or erratic RPM'),
('engine_noise','صوت ميكانيكي غير طبيعي','Abnormal mechanical noise'),
('oil_warning','تحذير ضغط الزيت','Oil pressure warning')
ON CONFLICT (symptom_key) DO NOTHING;
