import { Router } from 'express';
import { q } from '../db.js';
import { requireAuth } from '../auth.js';
import { id, notFound, str } from '../util.js';

// ข้อมูลของผู้ใช้ที่ login อยู่: บัตรสะสมแต้ม, การแจ้งเตือน, FCM token, ร้านของฉัน
const router = Router();
router.use(requireAuth);

const CARD_SELECT = `
  SELECT m.id, m.points, m.total_earned, m.total_redeemed, m.updated_at,
         p.id AS program_id, p.name AS program_name, p.earn_mode, p.unit_label, p.amount_per_point,
         p.points_required, p.reward_name,
         s.id AS shop_id, s.name AS shop_name, s.category AS shop_category, s.image_url AS shop_image_url,
         (m.points / p.points_required) AS rewards_available
    FROM memberships m
    JOIN programs p ON p.id = m.program_id
    JOIN shops s ON s.id = p.shop_id`;

/** GET /api/me/cards → บัตรสะสมแต้มทั้งหมดของฉัน */
router.get('/cards', async (req, res) => {
  const { rows } = await q(`${CARD_SELECT} WHERE m.user_id = $1 ORDER BY m.updated_at DESC`, [req.user.id]);
  res.json({ cards: rows });
});

/** GET /api/me/cards/:id → บัตร 1 ใบ + ประวัติ */
router.get('/cards/:id', async (req, res) => {
  const cardId = id(req.params.id);
  const { rows } = await q(`${CARD_SELECT} WHERE m.id = $1 AND m.user_id = $2`, [cardId, req.user.id]);
  if (!rows[0]) throw notFound('ไม่พบบัตรสะสมแต้ม');
  const tx = await q(
    'SELECT id, type, points, qty, amount, note, created_at FROM transactions WHERE membership_id = $1 ORDER BY created_at DESC LIMIT 100',
    [cardId],
  );
  res.json({ card: rows[0], transactions: tx.rows });
});

/** GET /api/me/shops → ร้านที่ฉันเป็นเจ้าของ (ทุกสถานะ) */
router.get('/shops', async (req, res) => {
  const { rows } = await q('SELECT * FROM shops WHERE owner_id = $1 ORDER BY created_at DESC', [req.user.id]);
  res.json({ shops: rows });
});

/** GET /api/me/notifications */
router.get('/notifications', async (req, res) => {
  const { rows } = await q(
    'SELECT * FROM notifications WHERE user_id = $1 ORDER BY created_at DESC LIMIT 100',
    [req.user.id],
  );
  const unread = rows.filter((n) => !n.read_at).length;
  res.json({ notifications: rows, unread });
});

/** PUT /api/me/notifications/read-all */
router.put('/notifications/read-all', async (req, res) => {
  await q('UPDATE notifications SET read_at = now() WHERE user_id = $1 AND read_at IS NULL', [req.user.id]);
  res.json({ message: 'อ่านทั้งหมดแล้ว' });
});

/** PUT /api/me/notifications/:id/read */
router.put('/notifications/:id/read', async (req, res) => {
  const { rowCount } = await q(
    'UPDATE notifications SET read_at = COALESCE(read_at, now()) WHERE id = $1 AND user_id = $2',
    [id(req.params.id), req.user.id],
  );
  if (!rowCount) throw notFound();
  res.json({ message: 'ok' });
});

/** DELETE /api/me/notifications/:id */
router.delete('/notifications/:id', async (req, res) => {
  await q('DELETE FROM notifications WHERE id = $1 AND user_id = $2', [id(req.params.id), req.user.id]);
  res.json({ message: 'ลบแล้ว' });
});

/** POST /api/me/devices { token, platform } → บันทึก FCM token (เรียกหลัง login และเมื่อ token เปลี่ยน) */
router.post('/devices', async (req, res) => {
  const token = str(req.body, 'token', { required: true, max: 4096, label: 'token' });
  const platform = str(req.body, 'platform', { max: 20 }) ?? 'android';
  await q(
    `INSERT INTO device_tokens (token, user_id, platform) VALUES ($1, $2, $3)
     ON CONFLICT (token) DO UPDATE SET user_id = EXCLUDED.user_id, platform = EXCLUDED.platform, updated_at = now()`,
    [token, req.user.id, platform],
  );
  res.status(201).json({ message: 'บันทึก token แล้ว' });
});

/** DELETE /api/me/devices  { token } → เรียกตอน logout */
router.delete('/devices', async (req, res) => {
  const token = str(req.body, 'token', { required: true, max: 4096, label: 'token' });
  await q('DELETE FROM device_tokens WHERE token = $1 AND user_id = $2', [token, req.user.id]);
  res.json({ message: 'ลบ token แล้ว' });
});

export default router;
