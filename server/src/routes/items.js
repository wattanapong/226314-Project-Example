import { Router } from 'express';
import { q } from '../db.js';
import { requireAuth } from '../auth.js';
import { badRequest, id, notFound } from '../util.js';
import { loadOwnedShop, productFields, programFields } from './shops.js';

// แก้ไข/ลบ สินค้า และ กติกาสะสมแต้ม ด้วย id ของตัวเอง
const router = Router();

async function loadItem(req, table, itemId) {
  const { rows } = await q(`SELECT * FROM ${table} WHERE id = $1`, [itemId]);
  if (!rows[0]) throw notFound();
  await loadOwnedShop(req, rows[0].shop_id); // ตรวจสิทธิ์เจ้าของร้าน
  return rows[0];
}

/** PUT /api/products/:id */
router.put('/products/:id', requireAuth, async (req, res) => {
  const item = await loadItem(req, 'products', id(req.params.id));
  const f = productFields(req.body, true);
  const { rows } = await q(
    `UPDATE products SET name = COALESCE($2, name), price = COALESCE($3, price),
        unit_label = COALESCE($4, unit_label), image_url = COALESCE($5, image_url),
        is_active = COALESCE($6, is_active)
      WHERE id = $1 RETURNING *`,
    [item.id, f.name, f.price, f.unit_label, f.image_url, f.is_active],
  );
  res.json({ product: rows[0] });
});

/** DELETE /api/products/:id */
router.delete('/products/:id', requireAuth, async (req, res) => {
  const item = await loadItem(req, 'products', id(req.params.id));
  await q('DELETE FROM products WHERE id = $1', [item.id]);
  res.json({ message: 'ลบสินค้าเรียบร้อย' });
});

/** PUT /api/programs/:id */
router.put('/programs/:id', requireAuth, async (req, res) => {
  const item = await loadItem(req, 'programs', id(req.params.id));
  const f = programFields(req.body, true);
  const mode = f.earn_mode ?? item.earn_mode;
  const perPoint = f.amount_per_point ?? item.amount_per_point;
  if (mode === 'amount' && !perPoint) throw badRequest('โหมดยอดเงินต้องระบุ amount_per_point');
  const { rows } = await q(
    `UPDATE programs SET name = COALESCE($2, name), earn_mode = COALESCE($3, earn_mode),
        unit_label = COALESCE($4, unit_label), amount_per_point = COALESCE($5, amount_per_point),
        points_required = COALESCE($6, points_required), reward_name = COALESCE($7, reward_name),
        product_id = COALESCE($8, product_id), is_active = COALESCE($9, is_active)
      WHERE id = $1 RETURNING *`,
    [item.id, f.name, f.earn_mode, f.unit_label, f.amount_per_point, f.points_required, f.reward_name, f.product_id, f.is_active],
  );
  res.json({ program: rows[0] });
});

/** DELETE /api/programs/:id  (บัตรสะสมแต้มของลูกค้าในกติกานี้จะถูกลบด้วย) */
router.delete('/programs/:id', requireAuth, async (req, res) => {
  const item = await loadItem(req, 'programs', id(req.params.id));
  await q('DELETE FROM programs WHERE id = $1', [item.id]);
  res.json({ message: 'ลบกติกาเรียบร้อย' });
});

export default router;
