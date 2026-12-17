import jwt from 'jsonwebtoken';
import { q } from './db.js';
import { HttpError, forbidden } from './util.js';

const secret = () => {
  const s = process.env.JWT_SECRET;
  if (!s) throw new Error('JWT_SECRET is not set');
  return s;
};

export function signToken(user) {
  return jwt.sign({ sub: user.id, role: user.role }, secret(), {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });
}

async function loadUser(req) {
  const header = req.get('authorization') || '';
  const [scheme, token] = header.split(' ');
  if (scheme !== 'Bearer' || !token) return null;
  let payload;
  try {
    payload = jwt.verify(token, secret());
  } catch {
    throw new HttpError(401, 'token ไม่ถูกต้องหรือหมดอายุ กรุณาเข้าสู่ระบบใหม่');
  }
  const { rows } = await q('SELECT * FROM users WHERE id = $1', [payload.sub]);
  const user = rows[0];
  if (!user || !user.is_active) throw new HttpError(401, 'บัญชีนี้ใช้งานไม่ได้');
  return user; // role อ่านจากฐานข้อมูลเสมอ (admin เปลี่ยนสิทธิ์แล้วมีผลทันที)
}

/** ต้อง login: แนบ req.user */
export async function requireAuth(req, res, next) {
  const user = await loadUser(req);
  if (!user) throw new HttpError(401, 'กรุณาเข้าสู่ระบบ');
  req.user = user;
  next();
}

/** login หรือไม่ก็ได้ (ใช้กับหน้าสาธารณะที่แสดงต่างกันตามผู้ใช้) */
export async function optionalAuth(req, res, next) {
  req.user = await loadUser(req);
  next();
}

/** จำกัดสิทธิ์: requireRole('admin') หรือ requireRole('seller', 'admin') */
export const requireRole = (...roles) => (req, res, next) => {
  if (!req.user) throw new HttpError(401, 'กรุณาเข้าสู่ระบบ');
  if (!roles.includes(req.user.role)) throw forbidden();
  next();
};
