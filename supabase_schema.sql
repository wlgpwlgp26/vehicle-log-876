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

-- 5. 기존 엑셀(2026.01 ~ 2026.05) 샘플 데이터 49건 넣기
-- (이미 데이터가 있으면 중복 삽입하지 않음)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.vehicle_logs LIMIT 1) THEN
    INSERT INTO public.vehicle_logs (log_date, driver, route, odo_before, odo_after, fuel_amount, note)
    VALUES
      -- 2026.01
      ('2026-01-27', '이동현', '회사 -> 고덕차량사업소 -> 회사', 33, 133, 0, ''),
      ('2026-01-28', '이동현', '회사 -> 고덕차량사업소 -> 회사', 133, 234, 0, ''),
      ('2026-01-29', '이동현', '회사 -> 인천귤현차량사업소 -> 회사', 234, 325, 0, ''),
      ('2026-01-30', '이동현', '회사 -> 고덕차량사업소 -> 회사', 325, 422, 0, ''),
      -- 2026.02
      ('2026-02-02', '이동현', '회사 -> 고덕차량사업소 -> 회사', 422, 515, 25447, ''),
      ('2026-02-03', '이동현', '회사 -> 고덕차량사업소 -> 회사', 515, 608, 0, ''),
      ('2026-02-04', '이동현', '회사 -> 인천귤현차량사업소 -> 회사', 608, 711, 0, ''),
      ('2026-02-05', '이동현', '회사 -> 고덕차량사업소 -> 회사', 711, 815, 36247, ''),
      ('2026-02-10', '이동현', '회사 -> 고덕차량사업소 -> 회사', 815, 917, 0, ''),
      ('2026-02-24', '이동현', '회사 -> 시흥차량사업소 -> 회사', 917, 1005, 0, ''),
      ('2026-02-26', '이동현', '회사 -> 시흥차량사업소 -> 회사', 1005, 1094, 0, ''),
      -- 2026.03
      ('2026-03-04', '이동현', '회사 -> 시흥차량사업소 -> 회사', 1094, 1180, 0, ''),
      ('2026-03-05', '이동현', '회사 -> 시흥차량사업소 -> 회사', 1180, 1266, 58923, ''),
      ('2026-03-06', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1266, 1356, 0, ''),
      ('2026-03-09', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1356, 1451, 25264, ''),
      ('2026-03-10', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1451, 1544, 0, ''),
      ('2026-03-11', '이동현', '회사 -> 시흥차량사업소 -> 회사', 1544, 1632, 30179, ''),
      ('2026-03-12', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1632, 1727, 0, ''),
      ('2026-03-13', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1727, 1821, 0, ''),
      ('2026-03-14', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1821, 1914, 0, ''),
      ('2026-03-17', '이동현', '회사 -> 고덕차량사업소 -> 회사', 1914, 2009, 38356, ''),
      ('2026-03-18', '이동현', '회사 -> 고덕차량사업소 -> 회사', 2009, 2105, 0, ''),
      ('2026-03-19', '이동현', '회사 -> 고덕차량사업소 -> 회사', 2105, 2200, 0, ''),
      ('2026-03-20', '이동현', '회사 -> 고덕차량사업소 -> 회사', 2200, 2296, 0, ''),
      ('2026-03-23', '이동현', '회사 -> 인천귤현차량사업소 -> 회사', 2296, 2408, 53963, ''),
      ('2026-03-24', '이동현', '회사 -> 인천귤현차량사업소 -> 회사', 2408, 2519, 0, ''),
      ('2026-03-25', '이동현', '회사 -> 고덕차량사업소 -> 회사', 2519, 2617, 0, ''),
      ('2026-03-27', '이동현', '회사 -> 인천귤현차량사업소 -> 회사', 2617, 2726, 0, ''),
      ('2026-03-30', '이동현', '회사 -> 인천귤현차량사업소 -> 회사', 2726, 2834, 50930, ''),
      ('2026-03-31', '이동현', '회사 -> 시흥차량사업소 -> 회사', 2834, 2920, 0, ''),
      -- 2026.04
      ('2026-04-01', '이동현', '회사 -> 시흥차량사업소 -> 회사', 2920, 3000, 0, ''),
      ('2026-04-02', '이동현', '회사 -> 시흥차량사업소 -> 회사', 3000, 3080, 45122, ''),
      ('2026-04-08', '이동현', '회사 -> 시흥차량사업소', 3080, 3120, 0, ''),
      ('2026-04-24', '이동현', '회사 -> 시흥차량사업소 -> 회사', 3120, 3183, 0, ''),
      -- 2026.05
      ('2026-05-02', '이동현', '회사 -> 고덕차량사업소 -> 회사', 3510, 3604, 0, ''),
      ('2026-05-04', '이동현', '회사 -> 시흥차량사업소 -> 회사', 3604, 3690, 0, ''),
      ('2026-05-06', '이동현', '회사 -> 귤현차량사업소 -> 회사', 3690, 3781, 0, ''),
      ('2026-05-07', '이동현', '회사 -> 귤현차량사업소 -> 회사', 3781, 3872, 0, ''),
      ('2026-05-08', '이동현', '회사 -> 시흥차량사업소 -> 회사', 3872, 3952, 0, ''),
      ('2026-05-11', '이동현', '회사 -> 시흥차량사업소 -> 회사', 3952, 4030, 0, ''),
      ('2026-05-12', '이동현', '회사 -> 시흥차량사업소 -> 회사', 4030, 4110, 0, ''),
      ('2026-05-13', '이동현', '회사 -> 신정차량사업소 -> 회사', 4110, 4188, 0, ''),
      ('2026-05-14', '이동현', '회사 -> 신정차량사업소 -> 회사', 4188, 4268, 0, ''),
      ('2026-05-18', '이동현', '회사 -> 귤현차량사업소 -> 회사', 4268, 4386, 0, ''),
      ('2026-05-19', '이동현', '회사 -> 시흥차량사업소 -> 귤현차량사업소 -> 회사', 4386, 4520, 0, ''),
      ('2026-05-20', '이동현', '회사 -> 군자차량사업소 -> 회사', 4520, 4607, 0, ''),
      ('2026-05-21', '이동현', '회사 -> 시흥차량사업소 -> 회사', 4607, 4697, 0, ''),
      ('2026-05-22', '이동현', '회사 -> 신정차량사업소 -> 회사', 4697, 4769, 0, ''),
      ('2026-05-26', '이동현', '회사 -> 시흥차량사업소 -> 회사', 4769, 4859, 0, '');
  END IF;
END $$;
