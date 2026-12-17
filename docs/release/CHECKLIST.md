# บท 8: Checklist นำ Loyalty Shop ขึ้น Google Play

## 1. เตรียมแอป
- [x] `applicationId = th.ac.up.cpe.loyaltyshop` (เปลี่ยนไม่ได้หลังอัปโหลดครั้งแรก)
- [x] `android:label="Loyalty Shop"`, ไอคอน: `fvm dart run flutter_launcher_icons`
- [x] `INTERNET`, `CAMERA`, `POST_NOTIFICATIONS` ใน `AndroidManifest.xml` – ไม่มีสิทธิ์ที่ไม่ได้ใช้
- [x] เวอร์ชัน `version: 1.0.0+1` ใน `pubspec.yaml` (เพิ่มเลขหลัง `+` ทุกครั้งที่อัปโหลด) และ `appVersion` ใน `lib/config.dart`
- [x] ไม่ใช้ exact alarm (ใช้ `inexactAllowWhileIdle`) จึงไม่ต้องกรอก declaration เพิ่ม

## 2. Signing + Build
```bash
keytool -genkey -v -keystore %USERPROFILE%\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
copy android\key.properties.example android\key.properties   # แก้รหัสผ่าน/ที่อยู่ไฟล์
fvm flutter clean
fvm flutter build appbundle
# ได้ไฟล์ build/app/outputs/bundle/release/app-release.aab
fvm flutter run --release   # ทดสอบบนมือถือจริงก่อนอัปโหลด
```
> สำรอง `upload-keystore.jks` และรหัสผ่านไว้นอกเครื่อง · ห้าม commit

## 3. Play Console → App content
| หัวข้อ | กรอก |
|---|---|
| Privacy policy | `https://mobile.antcv.org/privacy` |
| App access | ต้อง login → ให้บัญชีทดสอบ `seller@mobile.antcv.org / seller226314` และ `mobileinfo@cpe.ict.up.ac.th / mobile226314` พร้อมวิธีใช้ (สแกน QR ได้จากหน้า QR สมาชิกของอีกบัญชี) |
| Ads | ไม่มีโฆษณา |
| Content rating | แบบสอบถาม IARC: ไม่มีความรุนแรง/การพนัน/เนื้อหาผู้ใหญ่ |
| Target audience | 18 ปีขึ้นไป (ไม่ออกแบบสำหรับเด็ก) |
| Data safety | ดูตารางด้านล่าง |
| Data deletion | ในแอป: บัญชี → ลบบัญชี · เว็บ: `https://mobile.antcv.org/account/delete` |
| Financial / Health / News / Government | ไม่ใช่ |

### Data safety
| ข้อมูล | ประเภทใน Play Console | Collected / Shared | วัตถุประสงค์ |
|---|---|---|---|
| ชื่อ, อีเมล, เบอร์โทร | Personal info | Collected | Account management |
| ประวัติแต้ม/การแลกรางวัล | App activity → Other actions | Collected | App functionality |
| FCM installation ID (FID) | Device or other IDs | Collected | App functionality (แจ้งเตือน) |
| กล้อง | ไม่เก็บภาพ (ใช้สแกน QR ในเครื่อง) | Not collected | – |
- เข้ารหัสระหว่างส่ง (HTTPS): ใช่ · ผู้ใช้ขอลบข้อมูลได้: ใช่

## 4. Store listing
- ไอคอน 512×512: `docs/release/icon-512.png`
- Feature graphic 1024×500: `docs/release/feature-graphic-1024x500.png`
- ภาพหน้าจอมือถือ 2–8 รูป (แคปจาก release build ไม่มีแถบ debug): รายการร้าน, บัตรสะสม, QR สมาชิก, ผู้ขายให้แต้ม, Dashboard admin
- ข้อความ: ดู [store_listing.md](store_listing.md)

## 5. Testing → Production
1. Internal testing (ทีมตัวเอง) → ตรวจว่าติดตั้ง/เปิดได้
2. Closed testing: ผู้ทดสอบ ≥ 12 คน opt-in ต่อเนื่อง 14 วัน (บัญชีบุคคลที่สร้างหลัง 13 พ.ย. 2023)
3. Apply for production → แก้ตามผลรีวิว → Rollout
4. ทุกการอัปเดต: เพิ่ม `version: 1.0.1+2` แล้ว build .aab ใหม่
