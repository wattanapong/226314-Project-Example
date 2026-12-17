import bcrypt from 'bcryptjs';
import { pool } from '../src/db.js';
import { newMemberCode } from '../src/util.js';

// ข้อมูลตัวอย่างสำหรับสาธิตในห้องเรียน – เปลี่ยนรหัสผ่านทันทีหลัง deploy จริง
const users = [
  { email: 'admin@mobile.antcv.org', pass: 'admin226314', name: 'ผู้ดูแลระบบ', role: 'admin' },
  { email: 'seller@mobile.antcv.org', pass: 'seller226314', name: 'ลุงหมี หมาล่า', role: 'seller' },
  { email: 'mobileinfo@cpe.ict.up.ac.th', pass: 'mobile226314', name: 'Wattanapong', role: 'customer' },
];

const ids = {};
for (const u of users) {
  const { rows } = await pool.query(
    `INSERT INTO users (email, pass_hash, name, role, member_code) VALUES ($1, $2, $3, $4, $5)
     ON CONFLICT (email) DO UPDATE SET role = EXCLUDED.role RETURNING id, member_code`,
    [u.email, await bcrypt.hash(u.pass, 10), u.name, u.role, newMemberCode()],
  );
  ids[u.role] = rows[0].id;
  console.log(`${u.role.padEnd(8)} ${u.email} / ${u.pass}  member_code=${rows[0].member_code}`);
}

const exists = await pool.query('SELECT 1 FROM shops WHERE owner_id = $1', [ids.seller]);
if (!exists.rowCount) {
  const shop = (await pool.query(
    `INSERT INTO shops (owner_id, name, description, category, phone, address, lat, lng, status)
     VALUES ($1, 'หมาล่าย่างลุงหมี', 'หมาล่าย่างเตาถ่าน ไม้ละ 5 บาท ซื้อครบ 20 ไม้ แถม 1 ไม้', 'อาหาร',
             '054-466-666', 'หน้ามหาวิทยาลัยพะเยา', 19.0292, 99.8936, 'approved') RETURNING id`,
    [ids.seller],
  )).rows[0];
  const p = (await pool.query(
    `INSERT INTO products (shop_id, name, price, unit_label) VALUES
       ($1, 'หมาล่าหมู', 5, 'ไม้'), ($1, 'หมาล่าไก่', 5, 'ไม้'), ($1, 'หมาล่าเห็ดเข็มทอง', 10, 'ไม้'),
       ($1, 'ชาไทยเย็น', 25, 'แก้ว') RETURNING id`,
    [shop.id],
  )).rows;
  await pool.query(
    `INSERT INTO programs (shop_id, name, earn_mode, unit_label, amount_per_point, points_required, reward_name, product_id) VALUES
       ($1, 'ซื้อครบ 20 ไม้ แถม 1 ไม้', 'unit', 'ไม้', NULL, 20, 'หมาล่าหมู 1 ไม้', $2),
       ($1, 'ทุก 50 บาท = 1 แต้ม ครบ 10 แต้ม รับชาไทยฟรี', 'amount', 'แต้ม', 50, 10, 'ชาไทยเย็น 1 แก้ว', $3)`,
    [shop.id, p[0].id, p[3].id],
  );
  await pool.query(
    `INSERT INTO shops (owner_id, name, description, category, status)
     VALUES ($1, 'กาแฟดอยหลวง (รออนุมัติ)', 'ตัวอย่างร้านที่รอ admin อนุมัติ', 'เครื่องดื่ม', 'pending')`,
    [ids.customer],
  );
  console.log('seeded shops/products/programs');
}
await pool.end();
