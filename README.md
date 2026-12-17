# 226314-Project-Example – Loyalty Shop (ร้านค้าสะสมแต้ม)

แอปตัวอย่างของวิชา **226314 Mobile Software Development** มหาวิทยาลัยพะเยา
สร้างทีละบทเหมือนโปรเจคของนิสิต แต่ละบทติด **git tag** ให้ย้อนดูโค้ด ณ จุดนั้นได้

ร้านค้าเปิดร้านในแอป แล้วกำหนดกติกาสะสมแต้มเองได้ เช่น *หมาล่าไม้ละ 5 บาท ซื้อครบ 20 ไม้ แถม 1 ไม้ (สะสมยอดได้)*
ลูกค้าแสดง QR ของตัวเอง ผู้ขายสแกนเพื่อ **grant การซื้อ** หรือ **แลกรางวัล** และลูกค้าได้รับแจ้งเตือนทันที

| สิทธิ์ | ทำอะไรได้ |
|---|---|
| **customer** | ค้นหาร้าน, ดูกติกา, บัตรสะสมแต้ม + ประวัติ, QR สมาชิก, แจ้งเตือน, ขอเปิดร้าน |
| **seller** | จัดการร้าน/สินค้า/กติกาแลกแต้ม, สแกน QR → ให้แต้ม/แลกรางวัล, ดูลูกค้าและประวัติ |
| **admin** | อนุมัติร้าน, จัดการผู้ใช้และสิทธิ์, สถิติ, ส่งประกาศ (push) |

## โครงสร้าง repo
```
app/      แอป Flutter (Android)
server/   REST API ของ mobile.antcv.org (Node.js + Express + PostgreSQL) – เริ่มที่ tag ch5-api
docs/     เอกสารประกอบ เช่น docs/release (บท 8)
```

## Tag ตามบท
| Tag | บท | สิ่งที่เพิ่ม |
|---|---|---|
| `ch1-setup` | 1 Intro & Setup | สร้างโปรเจค, applicationId, ไอคอน, FVM |
| `ch2-dart` | 2 Dart & Flutter | model + กติกาคำนวณแต้มด้วย Dart ล้วน + unit test |
| `ch3-layout` | 3 UX/UI + Widgets | ธีม/ฟอนต์ไทย, ทุกหน้าจอ 3 สิทธิ์ด้วยข้อมูลจำลอง, หน้ารวมหน้าจอ |
| `ch4-navigation` | 4 Navigation & State | go_router, แท็บแยกตามสิทธิ์ (StatefulShellRoute), redirect ตาม login, Provider |
| `ch5-api` | 5 REST API & Auth | server จริง, dio + token, Register/Login/Forgot/ลบบัญชี, CRUD ทุกสิทธิ์ |
| `ch6-device` | 6 Local Data & Device | SQLite cache ใช้งาน offline, shared_preferences, สแกน QR (กล้อง + permission) |
| `ch7-notification` | 7 Notification | Local notification (ตั้งเวลา) + FCM push จาก server |
| `ch8-release` | 8 Release | signing, .aab, privacy policy, ลบบัญชีผ่านเว็บ, พร้อมขึ้น Google Play |

```bash
git clone <url> 226314-Project-Example
cd 226314-Project-Example
git tag                      # ดู tag ทั้งหมด
git checkout ch3-layout      # ย้อนไปดูโค้ดบท 3
git diff ch3-layout ch4-navigation -- app/lib   # ดูว่าบท 4 เปลี่ยนอะไร
git checkout main            # กลับมาเวอร์ชันล่าสุด
```

## รันแอป
```bash
cd app
fvm install && fvm flutter pub get
fvm flutter run
```

## Server (ตั้งแต่ tag `ch5-api`)
แอปเรียก `https://mobile.antcv.org` (ดู [server/API.md](server/API.md)) – รัน server บนเครื่องตัวเองได้ตาม [server/README.md](server/README.md)

> server ที่ deploy จริงแยกเป็น repo **226314-mobile.antcv.org** (โค้ดเดียวกับโฟลเดอร์ `server/` ณ tag `ch5-api`) – แก้ server ที่ repo นั้นเป็นหลัก
```bash
fvm flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000   # Emulator → localhost ของคอมพิวเตอร์
fvm flutter run --dart-define=USE_MOCK=true                        # ไม่ต่อ server ใช้ข้อมูลจำลอง
```
บัญชีทดลอง: `admin@mobile.antcv.org / admin226314` · `seller@mobile.antcv.org / seller226314` · `mobileinfo@cpe.ict.up.ac.th / mobile226314`
