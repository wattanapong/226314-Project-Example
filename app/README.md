# Loyalty Shop – แอป Flutter

```bash
fvm install && fvm flutter pub get
fvm flutter run                                   # ใช้ server จริง https://mobile.antcv.org
fvm flutter run --dart-define=USE_MOCK=true       # ข้อมูลจำลอง (ไม่ต้องมีเน็ต)
fvm flutter test                                  # unit + widget test
```

## โครงสร้าง `lib/`
```
main.dart            เริ่มแอป: เลือกแหล่งข้อมูล, init แจ้งเตือน, Provider
app.dart             MaterialApp.router + ธีม + เปิดหน้าจากการแตะแจ้งเตือน
router.dart          go_router: แท็บแยกตามสิทธิ์ + redirect ตาม login/role
config.dart          API_BASE_URL / USE_MOCK (--dart-define)
theme.dart           ธีม Material 3 + ฟอนต์ IBM Plex Sans Thai
models/              class ข้อมูล + fromJson/toJson + กติกาคำนวณแต้ม
data/                LoyaltyRepository (interface), MockRepository, ApiRepository, LocalDb (SQLite)
services/            ApiClient (dio), TokenStorage, NotificationService, PushService, camera permission
state/               AuthState, SettingsState (ChangeNotifier)
widgets/             widget ที่ใช้ซ้ำ (AsyncView, StampProgress, ShopTile ...)
pages/               auth / customer / account / seller / admin
```

## ตั้งค่า Firebase (บท 7 – Push notification)
1. Firebase Console → Add project → Add app **Android** ใส่ package `th.ac.up.cpe.loyaltyshop`
2. ดาวน์โหลด `google-services.json` วางที่ `android/app/` (ไฟล์นี้อยู่ใน .gitignore ห้าม commit)
3. `fvm flutter run` แล้วดู token ในหน้า ตั้งค่า → Push / หรือ log
4. ทดสอบส่ง: Firebase Console → Messaging → Send test message หรือให้ผู้ขายให้แต้ม (server ส่งให้อัตโนมัติ)

ถ้ายังไม่มี `google-services.json` แอปยังรันได้ – ปิดเฉพาะ push (local notification ยังทำงาน)

## นับจำนวนหน้า (ไม่นับ Splash / Login / Register / Forgot)
ลูกค้า 7 · บัญชี 5 · ผู้ขาย 10 · ผู้ดูแลระบบ 5 = **27 หน้า** (ตัวอย่างโปรเจคกลุ่ม 3–4 คน)
