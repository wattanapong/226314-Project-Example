// ทดสอบ API ทั้งระบบกับฐานข้อมูลจริง: DATABASE_URL=... JWT_SECRET=... npm test
// (ใช้ฐานข้อมูลทดสอบเท่านั้น – test จะสร้างผู้ใช้/ร้านใหม่ทุกครั้ง)
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { pool } from '../src/db.js';
import { sent } from '../src/services/push.js';

process.env.JWT_SECRET ||= 'test-secret';
process.env.NODE_ENV = 'test';

let server;
let base;
const uid = Date.now().toString(36);

async function call(method, path, { token, body } = {}) {
  const res = await fetch(base + path, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json;
  try { json = JSON.parse(text); } catch { json = text; }
  return { status: res.status, body: json };
}

before(async () => {
  server = createApp().listen(0);
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
});
after(async () => {
  server.close();
  await pool.end();
});

const S = {}; // state ข้ามขั้นตอน

test('register / login / me', async () => {
  for (const who of ['owner', 'cust', 'other']) {
    const r = await call('POST', '/api/auth/register', { body: { email: `${who}.${uid}@test.dev`, pass: 'secret123', name: `${who} ${uid}` } });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.member.role, 'customer');
    assert.match(r.body.member.member_code, /^M[A-Z0-9]{7}$/);
    S[who] = r.body;
  }
  const dup = await call('POST', '/api/auth/register', { body: { email: `cust.${uid}@test.dev`, pass: 'secret123', name: 'x' } });
  assert.equal(dup.status, 409);
  const bad = await call('POST', '/api/auth/login', { body: { email: `cust.${uid}@test.dev`, pass: 'wrong' } });
  assert.equal(bad.status, 401);
  const ok = await call('POST', '/api/auth/login', { body: { email: `CUST.${uid}@test.dev`, pass: 'secret123' } });
  assert.equal(ok.status, 200);
  assert.equal(ok.body.message, 'Login successful');
  const me = await call('GET', '/api/auth/me', { token: ok.body.token });
  assert.equal(me.body.member.email, `cust.${uid}@test.dev`);
  const noToken = await call('GET', '/api/me/cards');
  assert.equal(noToken.status, 401);
  const admin = await call('POST', '/api/auth/login', { body: { email: 'admin@mobile.antcv.org', pass: 'admin226314' } });
  assert.equal(admin.status, 200, 'run npm run seed first');
  S.admin = admin.body;
});

test('forgot / reset password', async () => {
  const f = await call('POST', '/api/auth/forgot', { body: { email: `other.${uid}@test.dev` } });
  assert.equal(f.status, 200);
  assert.match(f.body.dev_code, /^\d{6}$/);
  const unknown = await call('POST', '/api/auth/forgot', { body: { email: `nobody.${uid}@test.dev` } });
  assert.equal(unknown.status, 200);
  assert.equal(unknown.body.dev_code, undefined);
  const wrong = await call('POST', '/api/auth/reset', { body: { email: `other.${uid}@test.dev`, code: '000000', pass: 'newpass123' } });
  assert.equal(wrong.status, 400);
  const r = await call('POST', '/api/auth/reset', { body: { email: `other.${uid}@test.dev`, code: f.body.dev_code, pass: 'newpass123' } });
  assert.equal(r.status, 200);
  const again = await call('POST', '/api/auth/reset', { body: { email: `other.${uid}@test.dev`, code: f.body.dev_code, pass: 'x23456789' } });
  assert.equal(again.status, 400, 'code ใช้ซ้ำไม่ได้');
  const login = await call('POST', '/api/auth/login', { body: { email: `other.${uid}@test.dev`, pass: 'newpass123' } });
  assert.equal(login.status, 200);
});

test('open shop → admin approves → owner becomes seller', async () => {
  const c = await call('POST', '/api/shops', { token: S.owner.token, body: { name: `หมาล่า ${uid}`, category: 'อาหาร' } });
  assert.equal(c.status, 201);
  assert.equal(c.body.shop.status, 'pending');
  S.shop = c.body.shop;
  const list = await call('GET', '/api/shops');
  assert.ok(!list.body.shops.some((s) => s.id === S.shop.id), 'ร้าน pending ต้องไม่แสดงต่อสาธารณะ');
  const notAdmin = await call('PUT', `/api/admin/shops/${S.shop.id}/status`, { token: S.owner.token, body: { status: 'approved' } });
  assert.equal(notAdmin.status, 403);
  const a = await call('PUT', `/api/admin/shops/${S.shop.id}/status`, { token: S.admin.token, body: { status: 'approved' } });
  assert.equal(a.status, 200);
  const me = await call('GET', '/api/auth/me', { token: S.owner.token });
  assert.equal(me.body.member.role, 'seller');
});

test('seller manages products and programs', async () => {
  const p = await call('POST', `/api/shops/${S.shop.id}/products`, { token: S.owner.token, body: { name: 'หมาล่าหมู', price: 5, unit_label: 'ไม้' } });
  assert.equal(p.status, 201);
  const u = await call('PUT', `/api/products/${p.body.product.id}`, { token: S.owner.token, body: { price: 6 } });
  assert.equal(u.body.product.price, 6);
  const otherTry = await call('PUT', `/api/products/${p.body.product.id}`, { token: S.cust.token, body: { price: 1 } });
  assert.equal(otherTry.status, 403);
  const prog = await call('POST', `/api/shops/${S.shop.id}/programs`, {
    token: S.owner.token,
    body: { name: 'ซื้อครบ 20 ไม้ แถม 1 ไม้', unit_label: 'ไม้', points_required: 20, reward_name: 'หมาล่าหมู 1 ไม้', product_id: p.body.product.id },
  });
  assert.equal(prog.status, 201, JSON.stringify(prog.body));
  S.program = prog.body.program;
  const amount = await call('POST', `/api/shops/${S.shop.id}/programs`, {
    token: S.owner.token,
    body: { name: 'ทุก 50 บาท = 1 แต้ม', earn_mode: 'amount', amount_per_point: 50, points_required: 10, reward_name: 'ชาไทย' },
  });
  assert.equal(amount.status, 201);
  S.amountProgram = amount.body.program;
  const missing = await call('POST', `/api/shops/${S.shop.id}/programs`, { token: S.owner.token, body: { name: 'x', earn_mode: 'amount', points_required: 5, reward_name: 'y' } });
  assert.equal(missing.status, 400);
  const detail = await call('GET', `/api/shops/${S.shop.id}`);
  assert.equal(detail.body.programs.length, 2);
});

test('earn accumulates across purchases, reward unlock notifies, redeem deducts', async () => {
  const code = S.cust.member.member_code;
  const look = await call('GET', `/api/shops/${S.shop.id}/members/${code}`, { token: S.owner.token });
  assert.equal(look.status, 200);
  assert.equal(look.body.programs[0].points, 0);

  const e1 = await call('POST', `/api/shops/${S.shop.id}/earn`, { token: S.owner.token, body: { member_code: code, program_id: S.program.id, qty: 12 } });
  assert.equal(e1.status, 201, JSON.stringify(e1.body));
  assert.equal(e1.body.membership.points, 12);
  assert.equal(e1.body.membership.rewards_available, 0);

  const e2 = await call('POST', `/api/shops/${S.shop.id}/earn`, { token: S.owner.token, body: { member_code: code.toLowerCase(), program_id: S.program.id, qty: 9 } });
  assert.equal(e2.body.membership.points, 21);
  assert.equal(e2.body.membership.rewards_available, 1);
  assert.match(sent.at(-1).title, /แลกรางวัลได้แล้ว/);

  const amt = await call('POST', `/api/shops/${S.shop.id}/earn`, { token: S.owner.token, body: { member_code: code, program_id: S.amountProgram.id, amount: 175 } });
  assert.equal(amt.body.membership.points, 3, '175 บาท / 50 = 3 แต้ม');

  const custEarn = await call('POST', `/api/shops/${S.shop.id}/earn`, { token: S.cust.token, body: { member_code: code, program_id: S.program.id, qty: 99 } });
  assert.equal(custEarn.status, 403, 'ลูกค้า grant แต้มเองไม่ได้');

  const r = await call('POST', `/api/shops/${S.shop.id}/redeem`, { token: S.owner.token, body: { member_code: code, program_id: S.program.id } });
  assert.equal(r.status, 201);
  assert.equal(r.body.membership.points, 1);
  const r2 = await call('POST', `/api/shops/${S.shop.id}/redeem`, { token: S.owner.token, body: { member_code: code, program_id: S.program.id } });
  assert.equal(r2.status, 400, 'แต้มไม่พอ');

  const cards = await call('GET', '/api/me/cards', { token: S.cust.token });
  assert.equal(cards.body.cards.length, 2);
  const card = cards.body.cards.find((c) => c.program_id === S.program.id);
  const detail = await call('GET', `/api/me/cards/${card.id}`, { token: S.cust.token });
  assert.equal(detail.body.transactions.length, 3);
  const otherCard = await call('GET', `/api/me/cards/${card.id}`, { token: S.other.token });
  assert.equal(otherCard.status, 404);

  const tx = await call('GET', `/api/shops/${S.shop.id}/transactions`, { token: S.owner.token });
  assert.equal(tx.body.transactions.length, 4);
  const customers = await call('GET', `/api/shops/${S.shop.id}/customers`, { token: S.owner.token });
  assert.equal(customers.body.customers.length, 2);
});

test('notifications inbox + device tokens', async () => {
  const dev = await call('POST', '/api/me/devices', { token: S.cust.token, body: { token: `fcm-${uid}`, platform: 'android' } });
  assert.equal(dev.status, 201);
  const n = await call('GET', '/api/me/notifications', { token: S.cust.token });
  assert.ok(n.body.notifications.length >= 4);
  assert.equal(n.body.unread, n.body.notifications.length);
  await call('PUT', '/api/me/notifications/read-all', { token: S.cust.token });
  const n2 = await call('GET', '/api/me/notifications', { token: S.cust.token });
  assert.equal(n2.body.unread, 0);
  const b = await call('POST', '/api/admin/broadcast', { token: S.admin.token, body: { title: 'ประกาศ', body: 'ทดสอบ', role: 'customer' } });
  assert.equal(b.status, 201);
  assert.ok(sent.at(-1).tokens.includes(`fcm-${uid}`));
  const del = await call('DELETE', '/api/me/devices', { token: S.cust.token, body: { token: `fcm-${uid}` } });
  assert.equal(del.status, 200);
});

test('admin stats / users', async () => {
  const s = await call('GET', '/api/admin/stats', { token: S.admin.token });
  assert.ok(s.body.stats.users >= 3);
  const u = await call('GET', `/api/admin/users?q=${uid}`, { token: S.admin.token });
  assert.equal(u.body.users.length, 3);
  const ban = await call('PUT', `/api/admin/users/${S.other.member.id}`, { token: S.admin.token, body: { is_active: false } });
  assert.equal(ban.body.user.is_active, false);
  const login = await call('POST', '/api/auth/login', { body: { email: `other.${uid}@test.dev`, pass: 'newpass123' } });
  assert.equal(login.status, 403);
});

test('demo catalog for ch3–ch4', async () => {
  const r = await call('GET', '/api/demo/products?from=0&size=5&sortBy=price-asc');
  assert.equal(r.body.status, 200);
  assert.equal(r.body.data.products.length, 5);
  assert.ok(r.body.data.totalProduct >= 100);
  assert.ok(r.body.data.products[0].price <= r.body.data.products[1].price);
  assert.match(r.body.data.products[0].imageUrl, /^http.*\/images\/products\/A\d+\.png$/);
  const s = await call('POST', '/api/demo/products/search', { body: { category: 'CPU', skip: 0, take: 16 } });
  assert.equal(s.body.data.products.length, 16);
  const img = await fetch(base + '/images/products/A0134727.png');
  assert.equal(img.status, 200);
});

test('privacy + delete account (in-app and web)', async () => {
  const p = await fetch(base + '/privacy');
  assert.match(await p.text(), /Privacy Policy/);
  const wrong = await call('DELETE', '/api/auth/me', { token: S.cust.token, body: { pass: 'nope' } });
  assert.equal(wrong.status, 400);
  const d = await call('DELETE', '/api/auth/me', { token: S.cust.token, body: { pass: 'secret123' } });
  assert.equal(d.status, 200);
  const after = await call('GET', '/api/auth/me', { token: S.cust.token });
  assert.equal(after.status, 401);
  const web = await fetch(base + '/account/delete', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `email=owner.${uid}%40test.dev&pass=secret123`,
  });
  assert.equal(web.status, 200);
  const gone = await call('GET', `/api/shops/${S.shop.id}`);
  assert.equal(gone.status, 404, 'ร้านของ seller ที่ลบบัญชีต้องหายด้วย');
});
