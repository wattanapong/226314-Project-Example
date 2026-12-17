import { q } from '../db.js';
import { pushToUsers } from './push.js';

/**
 * บันทึกลงกล่องข้อความในแอป + ส่ง push (Online notification)
 * ไม่ให้ error ของ FCM ทำให้รายการหลักล้มเหลว
 */
export async function notifyUsers(userIds, { title, body, data = {} }) {
  const ids = [...new Set(userIds)].filter(Boolean);
  if (!ids.length) return;
  await q(
    `INSERT INTO notifications (user_id, title, body, data)
     SELECT unnest($1::int[]), $2, $3, $4::jsonb`,
    [ids, title, body, JSON.stringify(data)],
  );
  try {
    await pushToUsers(ids, { title, body, data });
  } catch (err) {
    console.error('[push] failed:', err.message);
  }
}

export async function notifyRole(role, payload) {
  const { rows } = await q('SELECT id FROM users WHERE role = $1 AND is_active', [role]);
  await notifyUsers(rows.map((r) => r.id), payload);
}
