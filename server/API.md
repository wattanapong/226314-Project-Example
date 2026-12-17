# API ของ mobile.antcv.org (Loyalty Shop)

Base URL: `https://mobile.antcv.org`  ·  ทุก request/response เป็น JSON (`Content-Type: application/json`)

- **Error** ทุกกรณีตอบ `{ "message": "..." }` พร้อม status code (400 ข้อมูลผิด, 401 ยังไม่ login/token หมดอายุ, 403 ไม่มีสิทธิ์, 404 ไม่พบ, 409 ซ้ำ/สถานะไม่ถูกต้อง, 429 ถี่เกินไป)
- **ยืนยันตัวตน** แนบ header `Authorization: Bearer <token>` (token ได้จาก login/register อายุ 7 วัน)
- **สิทธิ์ (role)**: `customer` (ค่าเริ่มต้นเมื่อสมัคร) · `seller` (ได้อัตโนมัติเมื่อ admin อนุมัติร้าน) · `admin`

## 1. Auth – ระบบสมาชิก

| Method | Path | Body | ผลลัพธ์ |
|---|---|---|---|
| POST | `/api/auth/register` | `{ email, pass, name }` | **201** `{ message, token, member }` |
| POST | `/api/auth/login` | `{ email, pass }` | **200** `{ message: "Login successful", token, member }` |
| POST | `/api/auth/forgot` | `{ email }` | 200 `{ message }` ส่งรหัส 6 หลักทางอีเมล (dev: มี `dev_code`) |
| POST | `/api/auth/reset` | `{ email, code, pass }` | 200 `{ message }` |
| GET | `/api/auth/me` 🔒 | – | `{ member }` |
| PUT | `/api/auth/me` 🔒 | `{ name?, phone? }` | `{ member }` |
| PUT | `/api/auth/password` 🔒 | `{ old_pass, new_pass }` | `{ message }` |
| DELETE | `/api/auth/me` 🔒 | `{ pass }` | `{ message }` ลบบัญชี + ข้อมูลทั้งหมด |

`member` = `{ id, name, email, phone, role, member_code, created_at }` – `member_code` (เช่น `M7WX9MRX`) ใช้สร้าง QR ให้ผู้ขายสแกน

> เข้ากันได้กับโค้ดเดิมใน repo 226314-Mobile (`ch5_x`): ใช้ `pass` และอ่าน `member` เหมือนเดิม

## 2. ร้านค้า (สาธารณะ + เจ้าของร้าน)

| Method | Path | สิทธิ์ | หมายเหตุ |
|---|---|---|---|
| GET | `/api/shops?q=&category=` | ทุกคน | ร้านที่อนุมัติแล้ว + สรุปกติกา, `categories` |
| GET | `/api/shops/:id` | ทุกคน | `{ shop, products, programs }` (เจ้าของ/admin เห็นร้านที่ยังไม่อนุมัติ) |
| POST | `/api/shops` | 🔒 ทุกคน | เปิดร้าน `{ name, description?, category?, phone?, address?, lat?, lng?, image_url? }` → `pending` |
| PUT | `/api/shops/:id` | 🔒 เจ้าของ/admin | แก้เฉพาะฟิลด์ที่ส่งมา |
| DELETE | `/api/shops/:id` | 🔒 เจ้าของ/admin | |
| POST | `/api/shops/:id/products` | 🔒 เจ้าของ | `{ name, price, unit_label?, image_url?, is_active? }` |
| PUT / DELETE | `/api/products/:id` | 🔒 เจ้าของ | |
| POST | `/api/shops/:id/programs` | 🔒 เจ้าของ | กติกาสะสมแต้ม (ดูด้านล่าง) |
| PUT / DELETE | `/api/programs/:id` | 🔒 เจ้าของ | |

หมวดหมู่ร้าน: `อาหาร`, `เครื่องดื่ม`, `ของหวาน`, `ร้านค้าทั่วไป`, `บริการ`

### กติกาสะสมแต้ม (program) – ผู้ขายกำหนดอัตราแลกเอง
| ฟิลด์ | ความหมาย | ตัวอย่าง "หมาล่าไม้ละ 5 บาท ซื้อครบ 20 ไม้ แถม 1 ไม้" |
|---|---|---|
| `earn_mode` | `unit` นับจำนวนชิ้น / `amount` นับยอดเงิน | `unit` |
| `unit_label` | หน่วยแต้ม | `ไม้` |
| `amount_per_point` | (เฉพาะ amount) กี่บาทได้ 1 แต้ม | – |
| `points_required` | สะสมครบเท่าไรแลกได้ 1 สิทธิ์ | `20` |
| `reward_name` | ของรางวัล | `หมาล่าหมู 1 ไม้` |
| `product_id` | (ไม่บังคับ) ผูกกับสินค้าของร้าน | |

แต้มสะสมต่อเนื่องข้ามการซื้อ (ซื้อ 12 ไม้ + 9 ไม้ = 21 ไม้ → แลกได้ 1 สิทธิ์ เหลือ 1 ไม้)

## 3. หน้าร้าน – ผู้ขาย grant การซื้อ

| Method | Path | Body | ผลลัพธ์ |
|---|---|---|---|
| GET | `/api/shops/:id/members/:member_code` 🔒 | – | `{ customer, programs[ points, rewards_available ] }` |
| POST | `/api/shops/:id/earn` 🔒 | `{ member_code, program_id, qty }` หรือ `{ ..., amount }` | 201 `{ message, customer, membership, transaction }` |
| POST | `/api/shops/:id/redeem` 🔒 | `{ member_code, program_id, rewards? }` | 201 `{ message, membership, transaction }` / 400 แต้มไม่พอ |
| GET | `/api/shops/:id/transactions?limit=50` 🔒 | – | ประวัติของร้าน |
| GET | `/api/shops/:id/customers` 🔒 | – | ลูกค้าที่มีบัตรของร้าน |

ทุกครั้งที่ earn/redeem server จะ **ส่ง push (FCM)** และบันทึกลงกล่องข้อความของลูกค้า
เมื่อแต้มครบ จะได้ข้อความ "แลกรางวัลได้แล้ว" (`data.type = reward_ready`)

## 4. ของฉัน (ลูกค้า/ทุกสิทธิ์) 🔒

| Method | Path | หมายเหตุ |
|---|---|---|
| GET | `/api/me/cards` | บัตรสะสมแต้มทั้งหมด (`points`, `points_required`, `rewards_available`, ข้อมูลร้าน) |
| GET | `/api/me/cards/:id` | บัตร 1 ใบ + `transactions` |
| GET | `/api/me/shops` | ร้านที่ฉันเป็นเจ้าของ (ทุกสถานะ) |
| GET | `/api/me/notifications` | `{ notifications, unread }` |
| PUT | `/api/me/notifications/:id/read` · `/api/me/notifications/read-all` | |
| DELETE | `/api/me/notifications/:id` | |
| POST | `/api/me/devices` | `{ token, platform }` บันทึก FCM token (หลัง login / onTokenRefresh) |
| DELETE | `/api/me/devices` | `{ token }` ตอน logout |

## 5. ผู้ดูแลระบบ 🔒 admin

| Method | Path | หมายเหตุ |
|---|---|---|
| GET | `/api/admin/stats` | ตัวเลขสรุป (ผู้ใช้, ร้าน, บัตร, แต้ม) |
| GET | `/api/admin/shops?status=pending` | |
| PUT | `/api/admin/shops/:id/status` | `{ status: approved | rejected | suspended | pending }` – approved → เจ้าของเป็น seller + push แจ้ง |
| GET | `/api/admin/users?q=&role=` | |
| PUT | `/api/admin/users/:id` | `{ role?, is_active? }` |
| POST | `/api/admin/broadcast` | `{ title, body, role? }` ส่งประกาศ (push) |

## 6. ข้อมูลตัวอย่างสำหรับบท 3–4 (ไม่ต้อง login)

| Method | Path | หมายเหตุ |
|---|---|---|
| GET | `/api/demo/products?from=0&size=20&sortBy=recommended|price-asc|price-desc&category=&q=` | `{ status: 200, data: { products, totalProduct } }` |
| POST | `/api/demo/products/search` | `{ category, skip, take, q }` (ตัวอย่าง http.post) |
| GET | `/api/demo/products/:id` · `/api/demo/categories` | |
| GET | `/images/products/<sku>.png` | รูปสินค้า |

สินค้า 1 รายการ: `{ id, sku, name, category, brand, price, normalPrice, discountPercent, imageUrl, imageUrlHover, isSoldOut, slug }`

## 7. หน้าเว็บสำหรับ Google Play
- `GET /privacy` – Privacy Policy (ใส่ URL นี้ใน Play Console)
- `GET /account/delete` – ฟอร์มขอลบบัญชีผ่านเว็บ (ใส่ใน Data safety → Data deletion)
- `GET /health` – ตรวจว่า server ทำงาน

## บัญชีตัวอย่าง (จาก `npm run seed` – เปลี่ยนรหัสผ่านหลัง deploy)
| สิทธิ์ | อีเมล | รหัสผ่าน |
|---|---|---|
| admin | admin@mobile.antcv.org | admin226314 |
| seller | seller@mobile.antcv.org | seller226314 (ร้าน "หมาล่าย่างลุงหมี") |
| customer | mobileinfo@cpe.ict.up.ac.th | mobile226314 |
