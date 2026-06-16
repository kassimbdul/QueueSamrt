-- ============================================================
-- QueueSmart SL — Supabase Database Schema
-- Run this in the Supabase SQL Editor (Dashboard → SQL Editor)
-- ============================================================

-- ────────────────────────────────────────────────────────────
-- 1. TABLES
-- ────────────────────────────────────────────────────────────

-- Profiles (auto-created from auth.users via trigger)
CREATE TABLE IF NOT EXISTS public.profiles (
  id           UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  full_name    TEXT NOT NULL DEFAULT '',
  phone        TEXT DEFAULT '',
  avatar_url   TEXT,
  linked_bank_id UUID,
  created_at   TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at   TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Banks
CREATE TABLE IF NOT EXISTS public.banks (
  id         UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name       TEXT NOT NULL,
  branch     TEXT NOT NULL DEFAULT '',
  logo_url   TEXT,
  is_active  BOOLEAN DEFAULT true NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Services (Withdrawal, Deposit, Customer Service)
CREATE TABLE IF NOT EXISTS public.services (
  id         UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name       TEXT NOT NULL,
  icon       TEXT DEFAULT 'generic',
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Queue Bookings
CREATE TABLE IF NOT EXISTS public.queue_bookings (
  id                  UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id             UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  bank_id             UUID REFERENCES public.banks(id) ON DELETE RESTRICT NOT NULL,
  service_id          UUID REFERENCES public.services(id) ON DELETE RESTRICT NOT NULL,
  queue_number        TEXT NOT NULL,
  status              TEXT DEFAULT 'pending' NOT NULL,
  booking_date        DATE NOT NULL,
  booking_time        TIME NOT NULL,
  estimated_wait_mins INTEGER DEFAULT 25,
  people_ahead        INTEGER DEFAULT 0,
  created_at          TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at          TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT queue_bookings_status_check CHECK (
    status IN ('pending', 'active', 'called', 'completed', 'cancelled')
  )
);

-- Digital Deposits
CREATE TABLE IF NOT EXISTS public.deposits (
  id             UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id        UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  bank_id        UUID REFERENCES public.banks(id) ON DELETE RESTRICT NOT NULL,
  amount         NUMERIC(15, 2) NOT NULL,
  currency       TEXT DEFAULT 'SLL' NOT NULL,
  payment_method TEXT NOT NULL,
  transaction_id TEXT UNIQUE,
  status         TEXT DEFAULT 'pending' NOT NULL,
  created_at     TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at     TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT deposits_payment_method_check CHECK (
    payment_method IN ('orange_money', 'africell_money', 'other_mobile_money')
  ),
  CONSTRAINT deposits_status_check CHECK (
    status IN ('pending', 'successful', 'failed')
  )
);

-- QR Withdrawal Codes
CREATE TABLE IF NOT EXISTS public.qr_withdrawals (
  id           UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id      UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  booking_id   UUID REFERENCES public.queue_bookings(id) ON DELETE SET NULL,
  reference_id TEXT NOT NULL UNIQUE,
  qr_data      TEXT NOT NULL,
  status       TEXT DEFAULT 'active' NOT NULL,
  expires_at   TIMESTAMPTZ,
  created_at   TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT qr_withdrawals_status_check CHECK (
    status IN ('active', 'used', 'expired')
  )
);

-- In-App Notifications
CREATE TABLE IF NOT EXISTS public.notifications (
  id         UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id    UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  title      TEXT NOT NULL,
  message    TEXT NOT NULL,
  type       TEXT DEFAULT 'general' NOT NULL,
  is_read    BOOLEAN DEFAULT false NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT notifications_type_check CHECK (
    type IN ('queue', 'deposit', 'qr', 'general')
  )
);

-- ────────────────────────────────────────────────────────────
-- 2. INDEXES
-- ────────────────────────────────────────────────────────────

CREATE INDEX IF NOT EXISTS idx_queue_bookings_user_id    ON public.queue_bookings(user_id);
CREATE INDEX IF NOT EXISTS idx_queue_bookings_status     ON public.queue_bookings(status);
CREATE INDEX IF NOT EXISTS idx_queue_bookings_date       ON public.queue_bookings(booking_date);
CREATE INDEX IF NOT EXISTS idx_deposits_user_id          ON public.deposits(user_id);
CREATE INDEX IF NOT EXISTS idx_qr_withdrawals_user_id   ON public.qr_withdrawals(user_id);
CREATE INDEX IF NOT EXISTS idx_qr_withdrawals_ref       ON public.qr_withdrawals(reference_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id    ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_unread     ON public.notifications(user_id, is_read);

-- ────────────────────────────────────────────────────────────
-- 3. ROW LEVEL SECURITY
-- ────────────────────────────────────────────────────────────

ALTER TABLE public.profiles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.banks          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.services       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.queue_bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deposits       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.qr_withdrawals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications  ENABLE ROW LEVEL SECURITY;

-- Profiles
CREATE POLICY "profiles_select_own"  ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "profiles_insert_own"  ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "profiles_update_own"  ON public.profiles FOR UPDATE USING (auth.uid() = id);

-- Banks (read-only for authenticated users)
CREATE POLICY "banks_select_auth"    ON public.banks    FOR SELECT TO authenticated USING (true);

-- Services (read-only for authenticated users)
CREATE POLICY "services_select_auth" ON public.services FOR SELECT TO authenticated USING (true);

-- Queue Bookings
CREATE POLICY "qb_select_own"  ON public.queue_bookings FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "qb_insert_own"  ON public.queue_bookings FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "qb_update_own"  ON public.queue_bookings FOR UPDATE USING (auth.uid() = user_id);

-- Deposits
CREATE POLICY "dep_select_own" ON public.deposits FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "dep_insert_own" ON public.deposits FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "dep_update_own" ON public.deposits FOR UPDATE USING (auth.uid() = user_id);

-- QR Withdrawals
CREATE POLICY "qr_select_own"  ON public.qr_withdrawals FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "qr_insert_own"  ON public.qr_withdrawals FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "qr_update_own"  ON public.qr_withdrawals FOR UPDATE USING (auth.uid() = user_id);

-- Notifications
CREATE POLICY "notif_select_own" ON public.notifications FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "notif_update_own" ON public.notifications FOR UPDATE USING (auth.uid() = user_id);

-- ────────────────────────────────────────────────────────────
-- 4. FUNCTIONS & TRIGGERS
-- ────────────────────────────────────────────────────────────

-- Auto-create profile row when a new user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, phone)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
    COALESCE(NEW.raw_user_meta_data->>'phone', '')
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Auto-update updated_at on row changes
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

CREATE TRIGGER profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER queue_bookings_updated_at
  BEFORE UPDATE ON public.queue_bookings
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER deposits_updated_at
  BEFORE UPDATE ON public.deposits
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- Generate sequential queue number (e.g. A01, W03, D02)
CREATE OR REPLACE FUNCTION public.generate_queue_number(
  p_service_id  UUID,
  p_booking_date DATE
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
  v_prefix       TEXT;
  v_count        INTEGER;
  v_service_name TEXT;
BEGIN
  SELECT name INTO v_service_name FROM public.services WHERE id = p_service_id;
  v_prefix := UPPER(LEFT(v_service_name, 1));

  SELECT COUNT(*) + 1 INTO v_count
  FROM public.queue_bookings
  WHERE service_id = p_service_id
    AND booking_date = p_booking_date;

  RETURN v_prefix || LPAD(v_count::TEXT, 2, '0');
END;
$$;

-- Count people ahead of a booking in the same bank+service+date slot
CREATE OR REPLACE FUNCTION public.get_queue_position(p_booking_id UUID)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_booking public.queue_bookings;
  v_position INTEGER;
BEGIN
  SELECT * INTO v_booking FROM public.queue_bookings WHERE id = p_booking_id;

  SELECT COUNT(*) INTO v_position
  FROM public.queue_bookings
  WHERE bank_id     = v_booking.bank_id
    AND service_id  = v_booking.service_id
    AND booking_date = v_booking.booking_date
    AND booking_time < v_booking.booking_time
    AND status IN ('pending', 'active');

  RETURN v_position;
END;
$$;

-- Generate a unique QWSL reference ID for QR withdrawals
CREATE OR REPLACE FUNCTION public.generate_reference_id()
RETURNS TEXT
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN 'QWSL' || UPPER(SUBSTRING(MD5(RANDOM()::TEXT || NOW()::TEXT), 1, 6));
END;
$$;

-- ────────────────────────────────────────────────────────────
-- 5. REALTIME
-- ────────────────────────────────────────────────────────────

-- Enable realtime so Flutter can subscribe to live queue/notification updates
ALTER PUBLICATION supabase_realtime ADD TABLE public.queue_bookings;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;

-- ────────────────────────────────────────────────────────────
-- 6. SEED DATA
-- ────────────────────────────────────────────────────────────

INSERT INTO public.banks (id, name, branch) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Rokel Commercial Bank',      'Freetown Main Branch'),
  ('22222222-2222-2222-2222-222222222222', 'Sierra Leone Commercial Bank','Siaka Stevens Branch'),
  ('33333333-3333-3333-3333-333333333333', 'Ecobank Sierra Leone',        'Hill Station Branch'),
  ('44444444-4444-4444-4444-444444444444', 'United Bank for Africa',      'Lumley Branch'),
  ('55555555-5555-5555-5555-555555555555', 'Access Bank Sierra Leone',    'Congo Cross Branch')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.services (id, name, icon, sort_order) VALUES
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Withdrawal',       'withdrawal', 1),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Deposit',          'deposit',    2),
  ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'Customer Service', 'support',    3)
ON CONFLICT (id) DO NOTHING;