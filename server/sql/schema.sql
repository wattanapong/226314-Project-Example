-- ============================================================
-- mobile.antcv.org : ร้านค้าสะสมแต้ม (Loyalty Shop) – PostgreSQL 14+
-- 3 สิทธิ์: admin / seller / customer
-- รันซ้ำได้ (IF NOT EXISTS) : npm run migrate
-- ============================================================

-- ผู้ใช้ทุกสิทธิ์อยู่ตารางเดียว แยกด้วย role
CREATE TABLE IF NOT EXISTS users (
  id          SERIAL PRIMARY KEY,
  email       TEXT NOT NULL UNIQUE,
  pass_hash   TEXT NOT NULL,
  name        TEXT NOT NULL,
  phone       TEXT,
  role        TEXT NOT NULL DEFAULT 'customer'
              CHECK (role IN ('admin', 'seller', 'customer')),
  member_code TEXT NOT NULL UNIQUE,          -- รหัสสมาชิก ใช้ทำ QR ให้ผู้ขายสแกน
  is_active   BOOLEAN NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- รหัส 6 หลักสำหรับ Forgot Password (เก็บแบบ hash)
CREATE TABLE IF NOT EXISTS password_resets (
  id         SERIAL PRIMARY KEY,
  user_id    INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  code_hash  TEXT NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ร้านค้า: seller เปิดร้าน → admin อนุมัติ
CREATE TABLE IF NOT EXISTS shops (
  id          SERIAL PRIMARY KEY,
  owner_id    INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name        TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  category    TEXT NOT NULL DEFAULT 'อาหาร',
  phone       TEXT,
  address     TEXT,
  lat         DOUBLE PRECISION,
  lng         DOUBLE PRECISION,
  image_url   TEXT,
  status      TEXT NOT NULL DEFAULT 'pending'
              CHECK (status IN ('pending', 'approved', 'rejected', 'suspended')),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- สินค้า/เมนูของร้าน
CREATE TABLE IF NOT EXISTS products (
  id         SERIAL PRIMARY KEY,
  shop_id    INT NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  price      NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
  unit_label TEXT NOT NULL DEFAULT 'ชิ้น',
  image_url  TEXT,
  is_active  BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- กติกาสะสมแต้มที่ผู้ขายกำหนดเอง
--   unit   : นับตามจำนวนชิ้น  เช่น ซื้อครบ 20 ไม้ แถม 1 ไม้
--   amount : นับตามยอดเงิน    เช่น ทุก 50 บาท = 1 แต้ม ครบ 10 แต้ม รับเครื่องดื่มฟรี
CREATE TABLE IF NOT EXISTS programs (
  id               SERIAL PRIMARY KEY,
  shop_id          INT NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
  name             TEXT NOT NULL,
  earn_mode        TEXT NOT NULL DEFAULT 'unit' CHECK (earn_mode IN ('unit', 'amount')),
  unit_label       TEXT NOT NULL DEFAULT 'แต้ม',
  amount_per_point NUMERIC(10, 2) CHECK (amount_per_point IS NULL OR amount_per_point > 0),
  points_required  INT NOT NULL CHECK (points_required > 0),
  reward_name      TEXT NOT NULL,
  product_id       INT REFERENCES products(id) ON DELETE SET NULL,
  is_active        BOOLEAN NOT NULL DEFAULT true,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- บัตรสะสมแต้มของลูกค้า 1 ใบต่อ 1 กติกา (ยอดสะสมต่อเนื่องข้ามการซื้อ)
CREATE TABLE IF NOT EXISTS memberships (
  id             SERIAL PRIMARY KEY,
  user_id        INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  program_id     INT NOT NULL REFERENCES programs(id) ON DELETE CASCADE,
  points         INT NOT NULL DEFAULT 0 CHECK (points >= 0),
  total_earned   INT NOT NULL DEFAULT 0,
  total_redeemed INT NOT NULL DEFAULT 0,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, program_id)
);

-- ประวัติ: ผู้ขาย grant การซื้อ (earn) / แลกรางวัล (redeem)
CREATE TABLE IF NOT EXISTS transactions (
  id            SERIAL PRIMARY KEY,
  membership_id INT NOT NULL REFERENCES memberships(id) ON DELETE CASCADE,
  type          TEXT NOT NULL CHECK (type IN ('earn', 'redeem', 'adjust')),
  points        INT NOT NULL,            -- + เมื่อ earn, - เมื่อ redeem
  qty           NUMERIC(10, 2),
  amount        NUMERIC(10, 2),
  note          TEXT,
  staff_id      INT REFERENCES users(id) ON DELETE SET NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- FCM token ของแต่ละเครื่อง
CREATE TABLE IF NOT EXISTS device_tokens (
  token      TEXT PRIMARY KEY,
  user_id    INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform   TEXT NOT NULL DEFAULT 'android',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- กล่องข้อความในแอป (ทุกการแจ้งเตือนที่ server ส่ง)
CREATE TABLE IF NOT EXISTS notifications (
  id         SERIAL PRIMARY KEY,
  user_id    INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title      TEXT NOT NULL,
  body       TEXT NOT NULL,
  data       JSONB NOT NULL DEFAULT '{}'::jsonb,
  read_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_shops_status       ON shops(status);
CREATE INDEX IF NOT EXISTS idx_products_shop      ON products(shop_id);
CREATE INDEX IF NOT EXISTS idx_programs_shop      ON programs(shop_id);
CREATE INDEX IF NOT EXISTS idx_memberships_user   ON memberships(user_id);
CREATE INDEX IF NOT EXISTS idx_tx_membership      ON transactions(membership_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id, created_at DESC);
