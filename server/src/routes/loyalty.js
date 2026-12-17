import { Router } from 'express';
import { q, tx } from '../db.js';
import { requireAuth } from '../auth.js';
import { HttpError, badRequest, id, notFound, num, str } from '../util.js';
import { loadOwnedShop } from './shops.js';
import { notifyUsers } from '../services/notify.js';

// งานหน้าร้านของผู้ขาย: สแกน QR ลูกค้า → grant การซื้อ (earn) / แลกรางวัล (redeem)
const router = Router();

/** คำนวณแต้มจากการซื้อ ตามกติกาของร้าน */
export function pointsFor(program, { qty, amount }) {
  if (program.earn_mode === 'amount') {
    if (!amount || amount <= 0) throw badRequest('กรุณาระบุยอดเงิน (amount)');
    return Math.floor(amount / Number(program.amount_per_point));
  }
  if (!qty || qty <= 0 || !Number.isInteger(qty)) throw badRequest('กรุณาระบุจำนวน (qty) เป็นจำนวนเต็ม');
  return qty;
}

export const rewardsAvailable = (points, program) => Math.floor(points / program.points_required);

async function loadCustomer(memberCode) {
  const { rows } = await q('SELECT id, name, member_code, is_active FROM users WHERE member_code = $1', [memberCode]);
  if (!rows[0] || !rows[0].is_active) throw notFound('ไม่พบสมาชิกจากรหัสนี้');
  return rows[0];
}

async function loadProgram(shopId, programId) {
  const { rows } = await q('SELECT * FROM programs WHERE id = $1 AND shop_id = $2', [programId, shopId]);
  if (!rows[0]) throw notFound('ไม่พบกติกาสะสมแต้มของร้านนี้');
  if (!rows[0].is_active) throw badRequest('กติกานี้ปิดใช้งานอยู่');
  return rows[0];
}

function requireApproved(shop) {
  if (shop.status !== 'approved') throw new HttpError(409, 'ร้านยังไม่ได้รับอนุมัติ จึงยังให้แต้มไม่ได้');
}

/** GET /api/shops/:id/members/:code → ข้อมูลลูกค้า + แต้มทุกกติกาของร้านนี้ */
router.get('/:id/members/:code', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  const customer = await loadCustomer(String(req.params.code).trim().toUpperCase());
  const { rows } = await q(
    `SELECT p.*, COALESCE(m.points, 0) AS points, m.id AS membership_id
       FROM programs p
       LEFT JOIN memberships m ON m.program_id = p.id AND m.user_id = $2
      WHERE p.shop_id = $1 AND p.is_active
      ORDER BY p.id`,
    [shop.id, customer.id],
  );
  res.json({
    customer: { id: customer.id, name: customer.name, member_code: customer.member_code },
    programs: rows.map((p) => ({ ...p, rewards_available: rewardsAvailable(p.points, p) })),
  });
});

/**
 * POST /api/shops/:id/earn  { member_code, program_id, qty | amount, note? }
 * ผู้ขาย grant การซื้อ → เพิ่มแต้ม (สะสมต่อจากยอดเดิม)
 */
router.post('/:id/earn', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  requireApproved(shop);
  const memberCode = str(req.body, 'member_code', { required: true, max: 20, label: 'รหัสสมาชิก' }).toUpperCase();
  const programId = num(req.body, 'program_id', { required: true, int: true, min: 1, label: 'กติกา' });
  const qty = num(req.body, 'qty', { int: true, min: 1, max: 10_000, label: 'จำนวน' });
  const amount = num(req.body, 'amount', { min: 0.01, max: 1_000_000, label: 'ยอดเงิน' });
  const note = str(req.body, 'note', { max: 200 });

  const customer = await loadCustomer(memberCode);
  if (customer.id === req.user.id) throw badRequest('ให้แต้มตัวเองไม่ได้');
  const program = await loadProgram(shop.id, programId);
  const points = pointsFor(program, { qty, amount });
  if (points <= 0) throw badRequest(`ยอดยังไม่ถึง ${program.amount_per_point} บาทต่อ 1 ${program.unit_label}`);

  const { membership, transaction, before } = await tx(async (client) => {
    const m = await client.query(
      `INSERT INTO memberships (user_id, program_id) VALUES ($1, $2)
       ON CONFLICT (user_id, program_id) DO UPDATE SET updated_at = now()
       RETURNING *`,
      [customer.id, program.id],
    );
    const beforePoints = m.rows[0].points;
    const upd = await client.query(
      `UPDATE memberships SET points = points + $2, total_earned = total_earned + $2, updated_at = now()
        WHERE id = $1 RETURNING *`,
      [m.rows[0].id, points],
    );
    const t = await client.query(
      `INSERT INTO transactions (membership_id, type, points, qty, amount, note, staff_id)
       VALUES ($1, 'earn', $2, $3, $4, $5, $6) RETURNING *`,
      [m.rows[0].id, points, qty, amount, note, req.user.id],
    );
    return { membership: upd.rows[0], transaction: t.rows[0], before: beforePoints };
  });

  const rewards = rewardsAvailable(membership.points, program);
  const unlocked = rewards > rewardsAvailable(before, program);
  await notifyUsers([customer.id], unlocked
    ? {
        title: `🎉 ${shop.name}: แลกรางวัลได้แล้ว`,
        body: `สะสมครบ ${program.points_required} ${program.unit_label} รับ ${program.reward_name} ได้ ${rewards} สิทธิ์`,
        data: { type: 'reward_ready', shop_id: shop.id, program_id: program.id, membership_id: membership.id },
      }
    : {
        title: `${shop.name}: +${points} ${program.unit_label}`,
        body: `ยอดสะสม ${membership.points}/${program.points_required} ${program.unit_label}`,
        data: { type: 'earn', shop_id: shop.id, program_id: program.id, membership_id: membership.id },
      });

  res.status(201).json({
    message: `เพิ่ม ${points} ${program.unit_label} ให้ ${customer.name} แล้ว`,
    customer: { id: customer.id, name: customer.name, member_code: customer.member_code },
    membership: { ...membership, rewards_available: rewards },
    transaction,
  });
});

/** POST /api/shops/:id/redeem  { member_code, program_id, rewards? = 1 } */
router.post('/:id/redeem', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  requireApproved(shop);
  const memberCode = str(req.body, 'member_code', { required: true, max: 20, label: 'รหัสสมาชิก' }).toUpperCase();
  const programId = num(req.body, 'program_id', { required: true, int: true, min: 1, label: 'กติกา' });
  const rewards = num(req.body, 'rewards', { int: true, min: 1, max: 100, label: 'จำนวนสิทธิ์' }) ?? 1;

  const customer = await loadCustomer(memberCode);
  const program = await loadProgram(shop.id, programId);
  const cost = rewards * program.points_required;

  const { membership, transaction } = await tx(async (client) => {
    const upd = await client.query(
      `UPDATE memberships SET points = points - $3, total_redeemed = total_redeemed + $3, updated_at = now()
        WHERE user_id = $1 AND program_id = $2 AND points >= $3 RETURNING *`,
      [customer.id, program.id, cost],
    );
    if (!upd.rowCount) throw badRequest(`แต้มไม่พอ ต้องใช้ ${cost} ${program.unit_label}`);
    const t = await client.query(
      `INSERT INTO transactions (membership_id, type, points, note, staff_id)
       VALUES ($1, 'redeem', $2, $3, $4) RETURNING *`,
      [upd.rows[0].id, -cost, `แลก ${program.reward_name} x${rewards}`, req.user.id],
    );
    return { membership: upd.rows[0], transaction: t.rows[0] };
  });

  await notifyUsers([customer.id], {
    title: `${shop.name}: แลกรางวัลสำเร็จ`,
    body: `รับ ${program.reward_name} x${rewards} คงเหลือ ${membership.points} ${program.unit_label}`,
    data: { type: 'redeem', shop_id: shop.id, program_id: program.id, membership_id: membership.id },
  });

  res.status(201).json({
    message: `แลก ${program.reward_name} x${rewards} ให้ ${customer.name} แล้ว`,
    membership: { ...membership, rewards_available: rewardsAvailable(membership.points, program) },
    transaction,
  });
});

/** GET /api/shops/:id/transactions?limit=50 → ประวัติของร้าน */
router.get('/:id/transactions', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  const limit = Math.min(Number(req.query.limit) || 50, 200);
  const { rows } = await q(
    `SELECT t.*, u.name AS customer_name, u.member_code, p.name AS program_name, p.unit_label
       FROM transactions t
       JOIN memberships m ON m.id = t.membership_id
       JOIN programs p ON p.id = m.program_id
       JOIN users u ON u.id = m.user_id
      WHERE p.shop_id = $1
      ORDER BY t.created_at DESC
      LIMIT $2`,
    [shop.id, limit],
  );
  res.json({ transactions: rows });
});

/** GET /api/shops/:id/customers → ลูกค้าที่มีบัตรสะสมแต้มของร้าน */
router.get('/:id/customers', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  const { rows } = await q(
    `SELECT u.id, u.name, u.member_code, p.id AS program_id, p.name AS program_name, p.unit_label,
            p.points_required, m.points, m.total_earned, m.total_redeemed, m.updated_at
       FROM memberships m
       JOIN programs p ON p.id = m.program_id
       JOIN users u ON u.id = m.user_id
      WHERE p.shop_id = $1
      ORDER BY m.updated_at DESC`,
    [shop.id],
  );
  res.json({ customers: rows });
});

export default router;
