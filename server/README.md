# mobile.antcv.org – API server

REST API ของแอปตัวอย่าง **Loyalty Shop** (ร้านค้าสะสมแต้ม 3 สิทธิ์) ใช้ Node.js + Express 5 + PostgreSQL
รายละเอียดทุก endpoint: [API.md](API.md)

## รันบนเครื่อง (พัฒนา)
```bash
cd server
cp .env.example .env          # แก้ DATABASE_URL, JWT_SECRET (NODE_ENV=development เพื่อให้ forgot คืน dev_code)
npm install
npm run migrate               # สร้างตาราง (รันซ้ำได้)
npm run seed                  # บัญชี admin/seller/customer + ร้านตัวอย่าง
npm run dev                   # http://localhost:3000
npm test                      # ทดสอบทั้งระบบ (ใช้ฐานข้อมูลทดสอบ)
```
ต้องใช้ Node.js 22.9 ขึ้นไป และ PostgreSQL 14 ขึ้นไป

## Deploy ที่ mobile.antcv.org
1. สร้างฐานข้อมูล
   ```bash
   sudo -u postgres createuser -P mobile
   sudo -u postgres createdb -O mobile mobile
   ```
2. วางโค้ดใน `/opt/mobile-api`, สร้าง `.env` (NODE_ENV=production, JWT_SECRET สุ่มยาว ๆ, SMTP สำหรับ forgot password)
3. `npm ci --omit=dev && npm run migrate && npm run seed`
4. รันเป็น service (systemd)
   ```ini
   # /etc/systemd/system/mobile-api.service
   [Unit]
   Description=mobile.antcv.org API
   After=network.target postgresql.service

   [Service]
   WorkingDirectory=/opt/mobile-api
   ExecStart=/usr/bin/node --env-file=.env src/index.js
   Restart=always
   User=www-data

   [Install]
   WantedBy=multi-user.target
   ```
   `sudo systemctl enable --now mobile-api`
5. Nginx reverse proxy (HTTPS ด้วย certbot)
   ```nginx
   server {
     server_name mobile.antcv.org;
     location / {
       proxy_pass http://127.0.0.1:3000;
       proxy_set_header Host $host;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_set_header X-Forwarded-Proto $scheme;
     }
   }
   ```

### ย้ายจาก server เดิม
`POST /api/auth/register` และ `POST /api/auth/login` ใช้ body `{ email, pass, (name) }` และคืน `member` เหมือนเดิม
โค้ดตัวอย่างบท 5 ใน repo 226314-Mobile จึงใช้ได้ทันที (ผู้ใช้เดิมต้องสมัครใหม่ หรือย้ายข้อมูลเข้าตาราง `users` โดย hash รหัสผ่านด้วย bcrypt)

## เปิดใช้ Push (FCM HTTP v1)
1. Firebase Console → Project settings → **Service accounts** → Generate new private key
2. วางไฟล์ไว้นอก repo เช่น `/opt/mobile-api/secrets/service-account.json` แล้วตั้ง `FIREBASE_SERVICE_ACCOUNT_FILE`
3. แอปต้องใช้ Firebase project เดียวกัน (`google-services.json` ของแอป)
ถ้ายังไม่ตั้งค่า server ยังทำงานได้ – การแจ้งเตือนจะอยู่ในกล่องข้อความของแอปเท่านั้น

> ห้าม commit `.env` และไฟล์ service account (อยู่ใน `.gitignore` แล้ว)

## โครงสร้าง
```
server/
├─ sql/schema.sql          ตารางทั้งหมด (9 ตาราง)
├─ src/
│  ├─ app.js               รวม route + error handler
│  ├─ auth.js              JWT, requireAuth, requireRole
│  ├─ routes/              auth, shops, items, loyalty, me, admin, demo, pages
│  └─ services/            push (FCM), mail (SMTP), notify (inbox + push)
├─ data/demo_products.json สินค้าตัวอย่างบท 3–4
├─ public/images/products  รูปสินค้าตัวอย่าง
└─ test/api.test.js        ทดสอบทุก flow
```
