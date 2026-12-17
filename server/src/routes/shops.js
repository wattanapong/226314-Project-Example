import { Router } from 'express';
import { q } from '../db.js';
import { optionalAuth, requireAuth } from '../auth.js';
import { badRequest, bool, forbidden, id, notFound, num, str } from '../util.js';
import { notifyRole } from '../services/notify.js';

const router = Router();

export const SHOP_CATEGORIES = ['อาหาร', 'เครื่องดื่ม', 'ของหวาน', 'ร้านค้าทั่วไป', 'บริการ'];

/** โหลดร้าน + ตรวจว่าเป็นเจ้าของหรือ admin */
export async function loadOwnedShop(req, shopId) {
  const { rows } = await q('SELECT * FROM shops WHERE id = $1', [shopId]);
  const shop = rows[0];
  if (!shop) throw notFound('ไม่พบร้านค้า');
  if (req.user.role !== 'admin' && shop.owner_id !== req.user.id) throw forbidden('คุณไม่ใช่เจ้าของร้านนี้');
  return shop;
}

function shopFields(body, partial = false) {
  const f = {
    name: str(body, 'name', { required: !partial, max: 100, label: 'ชื่อร้าน' }),
    description: str(body, 'description', { max: 1000, label: 'รายละเอียด' }),
    category: str(body, 'category', { max: 50, label: 'หมวดหมู่' }),
    phone: str(body, 'phone', { max: 20, label: 'เบอร์โทร' }),
    address: str(body, 'address', { max: 300, label: 'ที่อยู่' }),
    lat: num(body, 'lat', { min: -90, max: 90 }),
    lng: num(body, 'lng', { min: -180, max: 180 }),
    image_url: str(body, 'image_url', { max: 500 }),
  };
  if (f.category && !SHOP_CATEGORIES.includes(f.category)) {
    throw badRequest(`หมวดหมู่ต้องเป็นหนึ่งใน: ${SHOP_CATEGORIES.join(', ')}`);
  }
  return f;
}

/** GET /api/shops?q=&category=  → ร้านที่อนุมัติแล้ว (สาธารณะ) */
router.get('/', async (req, res) => {
  const search = req.query.q ? `%${String(req.query.q).trim()}%` : null;
  const category = req.query.category ? String(req.query.category) : null;
  const { rows } = await q(
    `SELECT s.id, s.name, s.description, s.category, s.address, s.phone, s.image_url, s.lat, s.lng,
            COALESCE(json_agg(json_build_object(
              'id', p.id, 'name', p.name, 'unit_label', p.unit_label,
              'points_required', p.points_required, 'reward_name', p.reward_name))
              FILTER (WHERE p.id IS NOT NULL), '[]') AS programs
       FROM shops s
       LEFT JOIN programs p ON p.shop_id = s.id AND p.is_active
      WHERE s.status = 'approved'
        AND ($1::text IS NULL OR s.name ILIKE $1 OR s.description ILIKE $1)
        AND ($2::text IS NULL OR s.category = $2)
      GROUP BY s.id
      ORDER BY s.name`,
    [search, category],
  );
  res.json({ shops: rows, categories: SHOP_CATEGORIES });
});

/** GET /api/shops/:id → ร้าน + สินค้า + กติกาสะสมแต้ม */
router.get('/:id', optionalAuth, async (req, res) => {
  const shopId = id(req.params.id);
  const { rows } = await q('SELECT * FROM shops WHERE id = $1', [shopId]);
  const shop = rows[0];
  const canSeeHidden = req.user && (req.user.role === 'admin' || req.user.id === shop?.owner_id);
  if (!shop || (shop.status !== 'approved' && !canSeeHidden)) throw notFound('ไม่พบร้านค้า');
  const [products, programs] = await Promise.all([
    q(`SELECT * FROM products WHERE shop_id = $1 ${canSeeHidden ? '' : 'AND is_active'} ORDER BY id`, [shopId]),
    q(`SELECT * FROM programs WHERE shop_id = $1 ${canSeeHidden ? '' : 'AND is_active'} ORDER BY id`, [shopId]),
  ]);
  res.json({ shop, products: products.rows, programs: programs.rows });
});

/** POST /api/shops → เปิดร้านใหม่ (สถานะ pending รอ admin อนุมัติ) */
router.post('/', requireAuth, async (req, res) => {
  const f = shopFields(req.body);
  const { rows } = await q(
    `INSERT INTO shops (owner_id, name, description, category, phone, address, lat, lng, image_url)
     VALUES ($1, $2, COALESCE($3, ''), COALESCE($4, 'อาหาร'), $5, $6, $7, $8, $9) RETURNING *`,
    [req.user.id, f.name, f.description, f.category, f.phone, f.address, f.lat, f.lng, f.image_url],
  );
  await notifyRole('admin', {
    title: 'มีร้านใหม่รออนุมัติ',
    body: `${rows[0].name} โดย ${req.user.name}`,
    data: { type: 'shop_pending', shop_id: rows[0].id },
  });
  res.status(201).json({ message: 'ส่งคำขอเปิดร้านแล้ว รอผู้ดูแลระบบอนุมัติ', shop: rows[0] });
});

/** PUT /api/shops/:id (เจ้าของ/admin) */
router.put('/:id', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  const f = shopFields(req.body, true);
  const { rows } = await q(
    `UPDATE shops SET
        name = COALESCE($2, name), description = COALESCE($3, description), category = COALESCE($4, category),
        phone = COALESCE($5, phone), address = COALESCE($6, address), lat = COALESCE($7, lat),
        lng = COALESCE($8, lng), image_url = COALESCE($9, image_url), updated_at = now()
      WHERE id = $1 RETURNING *`,
    [shop.id, f.name, f.description, f.category, f.phone, f.address, f.lat, f.lng, f.image_url],
  );
  res.json({ shop: rows[0] });
});

/** DELETE /api/shops/:id (เจ้าของ/admin) */
router.delete('/:id', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  await q('DELETE FROM shops WHERE id = $1', [shop.id]);
  res.json({ message: 'ลบร้านเรียบร้อย' });
});

// ---------- สินค้า ----------
function productFields(body, partial = false) {
  return {
    name: str(body, 'name', { required: !partial, max: 100, label: 'ชื่อสินค้า' }),
    price: num(body, 'price', { required: !partial, min: 0, max: 1_000_000, label: 'ราคา' }),
    unit_label: str(body, 'unit_label', { max: 20, label: 'หน่วย' }),
    image_url: str(body, 'image_url', { max: 500 }),
    is_active: bool(body, 'is_active'),
  };
}

/** POST /api/shops/:id/products */
router.post('/:id/products', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  const f = productFields(req.body);
  const { rows } = await q(
    `INSERT INTO products (shop_id, name, price, unit_label, image_url, is_active)
     VALUES ($1, $2, $3, COALESCE($4, 'ชิ้น'), $5, COALESCE($6, true)) RETURNING *`,
    [shop.id, f.name, f.price, f.unit_label, f.image_url, f.is_active],
  );
  res.status(201).json({ product: rows[0] });
});

// ---------- กติกาสะสมแต้ม ----------
function programFields(body, partial = false) {
  const f = {
    name: str(body, 'name', { required: !partial, max: 100, label: 'ชื่อกติกา' }),
    earn_mode: str(body, 'earn_mode', { max: 10 }),
    unit_label: str(body, 'unit_label', { max: 20, label: 'หน่วยแต้ม' }),
    amount_per_point: num(body, 'amount_per_point', { min: 0.01, max: 100_000, label: 'ยอดเงินต่อ 1 แต้ม' }),
    points_required: num(body, 'points_required', { required: !partial, min: 1, max: 10_000, int: true, label: 'แต้มที่ต้องสะสม' }),
    reward_name: str(body, 'reward_name', { required: !partial, max: 100, label: 'ของรางวัล' }),
    product_id: num(body, 'product_id', { min: 1, int: true }),
    is_active: bool(body, 'is_active'),
  };
  if (f.earn_mode && !['unit', 'amount'].includes(f.earn_mode)) throw badRequest('earn_mode ต้องเป็น unit หรือ amount');
  if (f.earn_mode === 'amount' && !f.amount_per_point && !partial) throw badRequest('โหมดยอดเงินต้องระบุ amount_per_point');
  return f;
}

/** POST /api/shops/:id/programs  เช่น { name:'หมาล่า 20 ไม้ แถม 1', unit_label:'ไม้', points_required:20, reward_name:'หมาล่า 1 ไม้' } */
router.post('/:id/programs', requireAuth, async (req, res) => {
  const shop = await loadOwnedShop(req, id(req.params.id));
  const f = programFields(req.body);
  if (f.product_id) {
    const p = await q('SELECT 1 FROM products WHERE id = $1 AND shop_id = $2', [f.product_id, shop.id]);
    if (!p.rowCount) throw badRequest('สินค้าที่ผูกกับกติกาต้องเป็นของร้านนี้');
  }
  const { rows } = await q(
    `INSERT INTO programs (shop_id, name, earn_mode, unit_label, amount_per_point, points_required, reward_name, product_id, is_active)
     VALUES ($1, $2, COALESCE($3, 'unit'), COALESCE($4, 'แต้ม'), $5, $6, $7, $8, COALESCE($9, true)) RETURNING *`,
    [shop.id, f.name, f.earn_mode, f.unit_label, f.amount_per_point, f.points_required, f.reward_name, f.product_id, f.is_active],
  );
  res.status(201).json({ program: rows[0] });
});

export { productFields, programFields };
export default router;
