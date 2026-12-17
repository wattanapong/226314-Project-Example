import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { q, tx } from '../db.js';
import { requireAuth, signToken } from '../auth.js';
import { HttpError, badRequest, isEmail, newMemberCode, publicMember, rateLimit, sixDigits, str } from '../util.js';
import { mailEnabled, sendMail } from '../services/mail.js';

const router = Router();
const limiter = rateLimit({ windowMs: 60_000, max: 20 });

function checkPassword(pass) {
  if (!pass || pass.length < 6) throw badRequest('รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร');
}

async function createUniqueMemberCode(client) {
  for (let i = 0; i < 5; i++) {
    const code = newMemberCode();
    const { rowCount } = await client.query('SELECT 1 FROM users WHERE member_code = $1', [code]);
    if (!rowCount) return code;
  }
  throw new Error('cannot generate member code');
}

/** POST /api/auth/register  { email, pass, name }  → 201 { message, token, member } */
router.post('/register', limiter, async (req, res) => {
  const email = str(req.body, 'email', { required: true, label: 'อีเมล' })?.toLowerCase();
  const pass = str(req.body, 'pass', { required: true, max: 100, label: 'รหัสผ่าน' });
  const name = str(req.body, 'name', { required: true, max: 100, label: 'ชื่อ' });
  if (!isEmail(email)) throw badRequest('รูปแบบอีเมลไม่ถูกต้อง');
  checkPassword(pass);

  const user = await tx(async (client) => {
    const exists = await client.query('SELECT 1 FROM users WHERE email = $1', [email]);
    if (exists.rowCount) throw new HttpError(409, 'อีเมลนี้ถูกใช้สมัครแล้ว');
    const code = await createUniqueMemberCode(client);
    const hash = await bcrypt.hash(pass, 10);
    const { rows } = await client.query(
      `INSERT INTO users (email, pass_hash, name, member_code) VALUES ($1, $2, $3, $4) RETURNING *`,
      [email, hash, name, code],
    );
    return rows[0];
  });
  res.status(201).json({ message: 'Register successful', token: signToken(user), member: publicMember(user) });
});

/** POST /api/auth/login  { email, pass }  → 200 { message, token, member } */
router.post('/login', limiter, async (req, res) => {
  const email = str(req.body, 'email', { required: true, label: 'อีเมล' })?.toLowerCase();
  const pass = str(req.body, 'pass', { required: true, label: 'รหัสผ่าน' });
  const { rows } = await q('SELECT * FROM users WHERE email = $1', [email]);
  const user = rows[0];
  if (!user || !(await bcrypt.compare(pass, user.pass_hash))) {
    throw new HttpError(401, 'อีเมลหรือรหัสผ่านไม่ถูกต้อง');
  }
  if (!user.is_active) throw new HttpError(403, 'บัญชีนี้ถูกระงับ กรุณาติดต่อผู้ดูแลระบบ');
  res.json({ message: 'Login successful', token: signToken(user), member: publicMember(user) });
});

/**
 * POST /api/auth/forgot  { email }  → 200 { message }
 * ตอบเหมือนกันเสมอ (ไม่บอกว่ามีอีเมลนี้ในระบบหรือไม่)
 * ถ้ายังไม่ตั้ง SMTP และไม่ใช่ production จะแนบ dev_code มาให้ทดสอบ
 */
router.post('/forgot', limiter, async (req, res) => {
  const email = str(req.body, 'email', { required: true, label: 'อีเมล' })?.toLowerCase();
  const response = { message: 'ถ้ามีบัญชีนี้ในระบบ เราได้ส่งรหัส 6 หลักไปที่อีเมลแล้ว (หมดอายุใน 15 นาที)' };
  const { rows } = await q('SELECT id, name FROM users WHERE email = $1 AND is_active', [email]);
  if (rows[0]) {
    const code = sixDigits();
    await q('UPDATE password_resets SET used_at = now() WHERE user_id = $1 AND used_at IS NULL', [rows[0].id]);
    await q(
      `INSERT INTO password_resets (user_id, code_hash, expires_at) VALUES ($1, $2, now() + interval '15 minutes')`,
      [rows[0].id, await bcrypt.hash(code, 10)],
    );
    const sentMail = await sendMail({
      to: email,
      subject: 'รหัสรีเซ็ตรหัสผ่าน – Loyalty Shop',
      text: `สวัสดี ${rows[0].name}\n\nรหัสรีเซ็ตรหัสผ่านของคุณคือ ${code}\nรหัสนี้หมดอายุใน 15 นาที\n\nถ้าคุณไม่ได้ขอรีเซ็ต ไม่ต้องทำอะไร`,
    });
    if (!sentMail && !mailEnabled() && process.env.NODE_ENV !== 'production') response.dev_code = code;
  }
  res.json(response);
});

/** POST /api/auth/reset  { email, code, pass }  → 200 { message } */
router.post('/reset', limiter, async (req, res) => {
  const email = str(req.body, 'email', { required: true, label: 'อีเมล' })?.toLowerCase();
  const code = str(req.body, 'code', { required: true, max: 6, label: 'รหัส 6 หลัก' });
  const pass = str(req.body, 'pass', { required: true, max: 100, label: 'รหัสผ่านใหม่' });
  checkPassword(pass);
  const { rows } = await q(
    `SELECT pr.id, pr.code_hash, u.id AS user_id
       FROM password_resets pr JOIN users u ON u.id = pr.user_id
      WHERE u.email = $1 AND pr.used_at IS NULL AND pr.expires_at > now()
      ORDER BY pr.created_at DESC LIMIT 1`,
    [email],
  );
  const reset = rows[0];
  if (!reset || !(await bcrypt.compare(code, reset.code_hash))) {
    throw badRequest('รหัสไม่ถูกต้องหรือหมดอายุแล้ว');
  }
  await tx(async (client) => {
    await client.query('UPDATE users SET pass_hash = $1, updated_at = now() WHERE id = $2', [await bcrypt.hash(pass, 10), reset.user_id]);
    await client.query('UPDATE password_resets SET used_at = now() WHERE id = $1', [reset.id]);
  });
  res.json({ message: 'ตั้งรหัสผ่านใหม่เรียบร้อย กรุณาเข้าสู่ระบบ' });
});

/** GET /api/auth/me → { member } */
router.get('/me', requireAuth, async (req, res) => {
  res.json({ member: publicMember(req.user) });
});

/** PUT /api/auth/me  { name?, phone? } → { member } */
router.put('/me', requireAuth, async (req, res) => {
  const name = str(req.body, 'name', { max: 100, label: 'ชื่อ' }) ?? req.user.name;
  const phone = req.body?.phone === undefined ? req.user.phone : str(req.body, 'phone', { max: 20, label: 'เบอร์โทร' });
  const { rows } = await q(
    'UPDATE users SET name = $1, phone = $2, updated_at = now() WHERE id = $3 RETURNING *',
    [name, phone, req.user.id],
  );
  res.json({ member: publicMember(rows[0]) });
});

/** PUT /api/auth/password  { old_pass, new_pass } */
router.put('/password', requireAuth, async (req, res) => {
  const oldPass = str(req.body, 'old_pass', { required: true, label: 'รหัสผ่านเดิม' });
  const newPass = str(req.body, 'new_pass', { required: true, max: 100, label: 'รหัสผ่านใหม่' });
  checkPassword(newPass);
  if (!(await bcrypt.compare(oldPass, req.user.pass_hash))) throw badRequest('รหัสผ่านเดิมไม่ถูกต้อง');
  await q('UPDATE users SET pass_hash = $1, updated_at = now() WHERE id = $2', [await bcrypt.hash(newPass, 10), req.user.id]);
  res.json({ message: 'เปลี่ยนรหัสผ่านเรียบร้อย' });
});

/**
 * DELETE /api/auth/me  { pass }  → ลบบัญชีและข้อมูลทั้งหมด (ข้อกำหนด Google Play)
 * ร้านที่เป็นเจ้าของ, บัตรสะสมแต้ม, ประวัติ, token, การแจ้งเตือน ถูกลบตาม ON DELETE CASCADE
 */
router.delete('/me', requireAuth, async (req, res) => {
  const pass = str(req.body, 'pass', { required: true, label: 'รหัสผ่าน' });
  if (!(await bcrypt.compare(pass, req.user.pass_hash))) throw badRequest('รหัสผ่านไม่ถูกต้อง');
  await deleteUser(req.user);
  res.json({ message: 'ลบบัญชีและข้อมูลที่เกี่ยวข้องเรียบร้อยแล้ว' });
});

export async function deleteUser(user) {
  if (user.role === 'admin') {
    const { rows } = await q("SELECT count(*)::int AS n FROM users WHERE role = 'admin' AND is_active");
    if (rows[0].n <= 1) throw badRequest('ไม่สามารถลบผู้ดูแลระบบคนสุดท้ายได้');
  }
  await q('DELETE FROM users WHERE id = $1', [user.id]);
}

export default router;
