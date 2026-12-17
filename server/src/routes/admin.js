import { Router } from 'express';
import { q, tx } from '../db.js';
import { requireAuth, requireRole } from '../auth.js';
import { badRequest, bool, id, notFound, publicMember, str } from '../util.js';
import { notifyRole, notifyUsers } from '../services/notify.js';

const router = Router();
router.use(requireAuth, requireRole('admin'));

/** GET /api/admin/stats → ตัวเลขสรุปสำหรับ Dashboard */
router.get('/stats', async (req, res) => {
  const { rows } = await q(`
    SELECT
      (SELECT count(*) FROM users)::int                                    AS users,
      (SELECT count(*) FROM users WHERE role = 'seller')::int              AS sellers,
      (SELECT count(*) FROM users WHERE role = 'customer')::int            AS customers,
      (SELECT count(*) FROM shops WHERE status = 'approved')::int          AS shops_approved,
      (SELECT count(*) FROM shops WHERE status = 'pending')::int           AS shops_pending,
      (SELECT count(*) FROM memberships)::int                              AS cards,
      (SELECT count(*) FROM transactions WHERE created_at > now() - interval '7 days')::int AS tx_7d,
      (SELECT COALESCE(sum(points), 0) FROM transactions WHERE type = 'earn')::int          AS points_earned,
      (SELECT COALESCE(-sum(points), 0) FROM transactions WHERE type = 'redeem')::int       AS points_redeemed`);
  res.json({ stats: rows[0] });
});

/** GET /api/admin/shops?status=pending */
router.get('/shops', async (req, res) => {
  const status = req.query.status ? String(req.query.status) : null;
  const { rows } = await q(
    `SELECT s.*, u.name AS owner_name, u.email AS owner_email
       FROM shops s JOIN users u ON u.id = s.owner_id
      WHERE ($1::text IS NULL OR s.status = $1)
      ORDER BY s.created_at DESC`,
    [status],
  );
  res.json({ shops: rows });
});

/** PUT /api/admin/shops/:id/status { status } → อนุมัติแล้วเจ้าของจะได้สิทธิ์ seller */
router.put('/shops/:id/status', async (req, res) => {
  const status = str(req.body, 'status', { required: true, max: 20, label: 'สถานะ' });
  if (!['pending', 'approved', 'rejected', 'suspended'].includes(status)) throw badRequest('สถานะไม่ถูกต้อง');
  const shop = await tx(async (client) => {
    const { rows } = await client.query(
      'UPDATE shops SET status = $2, updated_at = now() WHERE id = $1 RETURNING *',
      [id(req.params.id), status],
    );
    if (!rows[0]) throw notFound('ไม่พบร้านค้า');
    if (status === 'approved') {
      await client.query("UPDATE users SET role = 'seller', updated_at = now() WHERE id = $1 AND role = 'customer'", [rows[0].owner_id]);
    }
    return rows[0];
  });
  const text = { approved: 'ได้รับอนุมัติแล้ว เริ่มให้แต้มลูกค้าได้เลย', rejected: 'ไม่ผ่านการอนุมัติ', suspended: 'ถูกระงับชั่วคราว', pending: 'กลับเป็นรออนุมัติ' };
  await notifyUsers([shop.owner_id], {
    title: `ร้าน ${shop.name}`,
    body: text[status],
    data: { type: 'shop_status', shop_id: shop.id, status },
  });
  res.json({ shop });
});

/** GET /api/admin/users?q=&role= */
router.get('/users', async (req, res) => {
  const search = req.query.q ? `%${String(req.query.q).trim()}%` : null;
  const role = req.query.role ? String(req.query.role) : null;
  const { rows } = await q(
    `SELECT * FROM users
      WHERE ($1::text IS NULL OR name ILIKE $1 OR email ILIKE $1 OR member_code ILIKE $1)
        AND ($2::text IS NULL OR role = $2)
      ORDER BY created_at DESC LIMIT 200`,
    [search, role],
  );
  res.json({ users: rows.map((u) => ({ ...publicMember(u), is_active: u.is_active })) });
});

/** PUT /api/admin/users/:id { role?, is_active? } */
router.put('/users/:id', async (req, res) => {
  const userId = id(req.params.id);
  const role = str(req.body, 'role', { max: 20 });
  const isActive = bool(req.body, 'is_active');
  if (role && !['admin', 'seller', 'customer'].includes(role)) throw badRequest('role ไม่ถูกต้อง');
  if (userId === req.user.id && (role && role !== 'admin' || isActive === false)) {
    throw badRequest('ไม่สามารถลดสิทธิ์หรือระงับบัญชีของตัวเองได้');
  }
  const { rows } = await q(
    'UPDATE users SET role = COALESCE($2, role), is_active = COALESCE($3, is_active), updated_at = now() WHERE id = $1 RETURNING *',
    [userId, role, isActive],
  );
  if (!rows[0]) throw notFound('ไม่พบผู้ใช้');
  res.json({ user: { ...publicMember(rows[0]), is_active: rows[0].is_active } });
});

/** POST /api/admin/broadcast { title, body, role? } → ส่ง push ถึงทุกคน (หรือเฉพาะ role) */
router.post('/broadcast', async (req, res) => {
  const title = str(req.body, 'title', { required: true, max: 100, label: 'หัวข้อ' });
  const body = str(req.body, 'body', { required: true, max: 500, label: 'ข้อความ' });
  const role = str(req.body, 'role', { max: 20 });
  const payload = { title, body, data: { type: 'broadcast' } };
  if (role) {
    await notifyRole(role, payload);
  } else {
    const { rows } = await q('SELECT id FROM users WHERE is_active');
    await notifyUsers(rows.map((r) => r.id), payload);
  }
  res.status(201).json({ message: 'ส่งประกาศแล้ว' });
});

export default router;
