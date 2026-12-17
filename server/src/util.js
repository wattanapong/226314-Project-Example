import crypto from 'node:crypto';

export class HttpError extends Error {
  constructor(status, message, extra = {}) {
    super(message);
    this.status = status;
    this.extra = extra;
  }
}

export const badRequest = (m) => new HttpError(400, m);
export const notFound = (m = 'ไม่พบข้อมูล') => new HttpError(404, m);
export const forbidden = (m = 'ไม่มีสิทธิ์ทำรายการนี้') => new HttpError(403, m);

/** อ่านค่า string จาก body: required / trim / ความยาวสูงสุด */
export function str(body, key, { required = false, max = 500, label = key } = {}) {
  const raw = body?.[key];
  if (raw === undefined || raw === null || String(raw).trim() === '') {
    if (required) throw badRequest(`กรุณากรอก ${label}`);
    return null;
  }
  const v = String(raw).trim();
  if (v.length > max) throw badRequest(`${label} ยาวเกิน ${max} ตัวอักษร`);
  return v;
}

export function num(body, key, { required = false, min = -Infinity, max = Infinity, int = false, label = key } = {}) {
  const raw = body?.[key];
  if (raw === undefined || raw === null || raw === '') {
    if (required) throw badRequest(`กรุณาระบุ ${label}`);
    return null;
  }
  const v = Number(raw);
  if (!Number.isFinite(v) || (int && !Number.isInteger(v))) throw badRequest(`${label} ต้องเป็นตัวเลข${int ? 'จำนวนเต็ม' : ''}`);
  if (v < min || v > max) throw badRequest(`${label} ต้องอยู่ระหว่าง ${min} ถึง ${max}`);
  return v;
}

export function bool(body, key) {
  const raw = body?.[key];
  if (raw === undefined || raw === null) return null;
  return raw === true || raw === 'true' || raw === 1 || raw === '1';
}

export function id(param) {
  const v = Number(param);
  if (!Number.isInteger(v) || v <= 0) throw notFound();
  return v;
}

export const isEmail = (s) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(s ?? '');

/** รหัสสมาชิก 8 ตัว เช่น M7K2Q9XA (ไม่มี 0/O/1/I ให้อ่านง่าย) */
export function newMemberCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  const bytes = crypto.randomBytes(8);
  return 'M' + Array.from(bytes.subarray(0, 7), (b) => chars[b % chars.length]).join('');
}

export const sixDigits = () => String(crypto.randomInt(0, 1_000_000)).padStart(6, '0');

/** แปลงแถว users → ข้อมูลที่ส่งให้แอป (ไม่มี pass_hash) */
export function publicMember(u) {
  return {
    id: u.id,
    name: u.name,
    email: u.email,
    phone: u.phone,
    role: u.role,
    member_code: u.member_code,
    created_at: u.created_at,
  };
}

/** rate limit แบบง่ายในหน่วยความจำ (ต่อ IP + path) */
export function rateLimit({ windowMs = 60_000, max = 20 } = {}) {
  const hits = new Map();
  return (req, res, next) => {
    const key = `${req.ip}|${req.baseUrl}${req.path}`;
    const now = Date.now();
    const rec = hits.get(key);
    if (!rec || now - rec.start > windowMs) {
      hits.set(key, { start: now, count: 1 });
      return next();
    }
    rec.count += 1;
    if (rec.count > max) {
      return res.status(429).json({ message: 'ส่งคำขอถี่เกินไป กรุณาลองใหม่ภายหลัง' });
    }
    next();
  };
}
