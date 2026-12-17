import { Router } from 'express';
import fs from 'node:fs';

// ข้อมูลสินค้าตัวอย่าง (อ่านอย่างเดียว) สำหรับบท 3–4 ของ repo 226314-Mobile
// ไม่ต้อง login – ใช้ฝึก http / dio / FutureBuilder / pagination
const router = Router();
const products = JSON.parse(fs.readFileSync(new URL('../../data/demo_products.json', import.meta.url), 'utf8'));

function absolute(req, p) {
  const base = process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`;
  return { ...p, imageUrl: base + p.imageUrl, imageUrlHover: base + p.imageUrl };
}

function search(req, { q, category, sortBy, from, size }) {
  let list = products;
  if (category) list = list.filter((p) => p.category.toLowerCase() === String(category).toLowerCase());
  if (q) {
    const k = String(q).toLowerCase();
    list = list.filter((p) => p.name.toLowerCase().includes(k));
  }
  if (sortBy === 'price-asc') list = [...list].sort((a, b) => a.price - b.price);
  else if (sortBy === 'price-desc') list = [...list].sort((a, b) => b.price - a.price);
  const start = Math.max(Number(from) || 0, 0);
  const take = Math.min(Math.max(Number(size) || 20, 1), 100);
  return {
    status: 200,
    data: { products: list.slice(start, start + take).map((p) => absolute(req, p)), totalProduct: list.length },
  };
}

/** GET /api/demo/products?from=0&size=20&sortBy=recommended|price-asc|price-desc&category=CPU&q=ryzen */
router.get('/products', (req, res) => {
  res.json(search(req, req.query));
});

/** POST /api/demo/products/search { category, skip, take, q } (ตัวอย่าง http.post) */
router.post('/products/search', (req, res) => {
  const b = req.body ?? {};
  res.json(search(req, { q: b.q, category: b.category, sortBy: b.sortBy, from: b.skip, size: b.take }));
});

/** GET /api/demo/products/:id */
router.get('/products/:id', (req, res) => {
  const p = products.find((x) => x.id === Number(req.params.id));
  if (!p) return res.status(404).json({ message: 'ไม่พบสินค้า' });
  res.json({ status: 200, data: absolute(req, p) });
});

/** GET /api/demo/categories */
router.get('/categories', (req, res) => {
  res.json({ categories: [...new Set(products.map((p) => p.category))] });
});

export default router;
