import { Router, urlencoded } from 'express';
import bcrypt from 'bcryptjs';
import { q } from '../db.js';
import { deleteUser } from './auth.js';

// หน้าเว็บสาธารณะที่ Google Play ต้องการ: Privacy Policy และลิงก์ขอลบบัญชี
const router = Router();

const page = (title, body) => `<!doctype html><html lang="th"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><title>${title}</title>
<style>body{font-family:'Noto Sans Thai','Leelawadee UI',sans-serif;max-width:720px;margin:2rem auto;padding:0 1rem;line-height:1.7;color:#222}
h1{color:#b3261e}input,button{font:inherit;padding:.5rem;margin:.25rem 0;width:100%;box-sizing:border-box}
button{background:#b3261e;color:#fff;border:0;border-radius:8px}.box{border:1px solid #ddd;border-radius:12px;padding:1rem}</style>
</head><body>${body}</body></html>`;

const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

router.get('/privacy', (req, res) => {
  res.type('html').send(page('นโยบายความเป็นส่วนตัว – Loyalty Shop', `
<h1>นโยบายความเป็นส่วนตัว (Privacy Policy)</h1>
<p>แอป Loyalty Shop เป็นแอปตัวอย่างของรายวิชา 226314 Mobile Software Development มหาวิทยาลัยพะเยา</p>
<h2>ข้อมูลที่เก็บ</h2>
<ul><li>ชื่อ อีเมล เบอร์โทร (ถ้ากรอก) – ใช้สร้างบัญชีและแสดงในบัตรสะสมแต้ม</li>
<li>ประวัติการสะสมและแลกแต้มที่ร้านค้าบันทึกให้</li>
<li>FCM token ของอุปกรณ์ – ใช้ส่งการแจ้งเตือน</li>
<li>รูปจากกล้อง/แกลเลอรีที่ผู้ขายเลือกเป็นรูปร้าน (ถ้ามี) และกล้องใช้สแกน QR เท่านั้น ไม่เก็บภาพ</li></ul>
<h2>การส่งต่อข้อมูล</h2>
<p>ไม่ขายหรือส่งต่อข้อมูลให้บุคคลอื่น ข้อมูลเก็บบนเซิร์ฟเวอร์ mobile.antcv.org และใช้ Firebase Cloud Messaging ของ Google เพื่อส่งการแจ้งเตือน</p>
<h2>การลบบัญชี</h2>
<p>ลบได้ในแอป (โปรไฟล์ → ลบบัญชี) หรือที่ <a href="/account/delete">${esc((process.env.PUBLIC_BASE_URL || '') + '/account/delete')}</a> ข้อมูลทั้งหมดจะถูกลบทันที</p>
<h2>ติดต่อ</h2><p>mobileinfo@cpe.ict.up.ac.th</p>`));
});

router.get('/account/delete', (req, res) => {
  res.type('html').send(page('ขอลบบัญชี – Loyalty Shop', `
<h1>ขอลบบัญชีและข้อมูล</h1>
<p>การลบจะลบบัญชี ร้านค้าที่คุณเป็นเจ้าของ บัตรสะสมแต้ม ประวัติ และการแจ้งเตือนทั้งหมดอย่างถาวร</p>
<form class="box" method="post" action="/account/delete">
<label>อีเมล<input name="email" type="email" required></label>
<label>รหัสผ่าน<input name="pass" type="password" required></label>
<button type="submit">ลบบัญชีถาวร</button></form>`));
});

router.post('/account/delete', urlencoded({ extended: false }), async (req, res) => {
  const email = String(req.body?.email ?? '').trim().toLowerCase();
  const pass = String(req.body?.pass ?? '');
  const { rows } = await q('SELECT * FROM users WHERE email = $1', [email]);
  if (!rows[0] || !(await bcrypt.compare(pass, rows[0].pass_hash))) {
    return res.status(400).type('html').send(page('ลบบัญชีไม่สำเร็จ', '<h1>อีเมลหรือรหัสผ่านไม่ถูกต้อง</h1><p><a href="/account/delete">ลองอีกครั้ง</a></p>'));
  }
  try {
    await deleteUser(rows[0]);
  } catch (e) {
    return res.status(400).type('html').send(page('ลบบัญชีไม่สำเร็จ', `<h1>${esc(e.message)}</h1>`));
  }
  res.type('html').send(page('ลบบัญชีแล้ว', '<h1>ลบบัญชีและข้อมูลทั้งหมดเรียบร้อยแล้ว</h1>'));
});

export default router;
