-- =====================================================================
-- 법인차량운행일지 (876로 2238) - Supabase DB 초기 설정 SQL
-- 사용법: Supabase 대시보드 > SQL Editor > New query > 전체 붙여넣기 > Run
-- =====================================================================

-- 1. 운행 기록 테이블
CREATE TABLE IF NOT EXISTS public.vehicle_logs (
  id BIGSERIAL PRIMARY KEY,
  log_date DATE NOT NULL,
  driver TEXT NOT NULL,
  route TEXT NOT NULL,
  odo_before INTEGER NOT NULL CHECK (odo_before >= 0),
  odo_after INTEGER NOT NULL CHECK (odo_after >= odo_before),
  distance INTEGER GENERATED ALWAYS AS (odo_after - odo_before) STORED,
  fuel_amount INTEGER NOT NULL DEFAULT 0 CHECK (fuel_amount >= 0),
  note TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_vehicle_logs_date_odo
  ON public.vehicle_logs (log_date DESC, odo_after DESC);

-- 2. 차량 기본 설정 테이블 (단일 차량 876로 2238)
CREATE TABLE IF NOT EXISTS public.vehicle_settings (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  department TEXT NOT NULL DEFAULT '진단 1팀',
  manager TEXT NOT NULL DEFAULT '이동현',
  vehicle_no TEXT NOT NULL DEFAULT '876로 2238',
  fuel_type TEXT NOT NULL DEFAULT 'LPG',
  form_code TEXT NOT NULL DEFAULT 'RQC001-01(0)',
  company TEXT NOT NULL DEFAULT 'ROTECO',
  paper_size TEXT NOT NULL DEFAULT 'A4(210x297)',
  drivers TEXT[] NOT NULL DEFAULT ARRAY['이동현'],
  frequent_routes TEXT[] NOT NULL DEFAULT ARRAY[
    '고덕차량사업소',
    '시흥차량사업소',
    '인천귤현차량사업소',
    '신정차량사업소',
    '군자차량사업소'
  ],
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 기본 설정 1행 생성 (중복 무시)
INSERT INTO public.vehicle_settings (id)
VALUES (1)
ON CONFLICT (id) DO NOTHING;

-- 3. updated_at 자동 갱신 트리거
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_vehicle_logs_updated_at ON public.vehicle_logs;
CREATE TRIGGER trg_vehicle_logs_updated_at
  BEFORE UPDATE ON public.vehicle_logs
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_vehicle_settings_updated_at ON public.vehicle_settings;
CREATE TRIGGER trg_vehicle_settings_updated_at
  BEFORE UPDATE ON public.vehicle_settings
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 4. RLS (행 수준 보안) - 링크 공유형 공동 운행일지 정책
ALTER TABLE public.vehicle_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all on vehicle_logs" ON public.vehicle_logs;
CREATE POLICY "Allow all on vehicle_logs"
  ON public.vehicle_logs
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all on vehicle_settings" ON public.vehicle_settings;
CREATE POLICY "Allow all on vehicle_settings"
  ON public.vehicle_settings
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

-- 5. 2027년 1월 1일부터 신규 기록 시작 (기존 샘플 데이터 없음)
