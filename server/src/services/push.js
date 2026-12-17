import fs from 'node:fs';
import { q } from '../db.js';

// ส่ง push ผ่าน FCM HTTP v1 ด้วย firebase-admin
// ตั้งค่า FIREBASE_SERVICE_ACCOUNT_FILE=/path/service-account.json ใน .env
let messaging = null;
let initTried = false;

async function getMessaging() {
  if (initTried) return messaging;
  initTried = true;
  const file = process.env.FIREBASE_SERVICE_ACCOUNT_FILE;
  if (!file || !fs.existsSync(file)) {
    console.warn('[push] FIREBASE_SERVICE_ACCOUNT_FILE not set – push disabled (in-app inbox still works)');
    return null;
  }
  const { initializeApp, cert } = await import('firebase-admin/app');
  const { getMessaging: gm } = await import('firebase-admin/messaging');
  const app = initializeApp({ credential: cert(JSON.parse(fs.readFileSync(file, 'utf8'))) });
  messaging = gm(app);
  return messaging;
}

/** สำหรับ test: แทนที่ตัวส่งจริง */
export const sent = [];
export function _setMessagingForTest(m) {
  messaging = m;
  initTried = true;
}

/**
 * ส่งแจ้งเตือนถึงทุกเครื่องของผู้ใช้
 * data ต้องเป็น string ทั้งหมด (ข้อกำหนดของ FCM)
 */
export async function pushToUsers(userIds, { title, body, data = {} }) {
  if (!userIds.length) return { success: 0, failure: 0 };
  const { rows } = await q('SELECT token FROM device_tokens WHERE user_id = ANY($1::int[])', [userIds]);
  const tokens = rows.map((r) => r.token);
  sent.push({ userIds, title, body, data, tokens });
  if (sent.length > 100) sent.shift();
  const m = await getMessaging();
  if (!m || tokens.length === 0) return { success: 0, failure: 0 };

  const stringData = Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)]));
  const res = await m.sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: stringData,
    android: { priority: 'high', notification: { channelId: 'loyalty' } },
  });

  // ลบ token ที่ใช้ไม่ได้แล้ว (ถอนแอป / ล้างข้อมูล)
  const dead = [];
  res.responses.forEach((r, i) => {
    const code = r.error?.code;
    if (code === 'messaging/registration-token-not-registered' || code === 'messaging/invalid-registration-token') {
      dead.push(tokens[i]);
    }
  });
  if (dead.length) await q('DELETE FROM device_tokens WHERE token = ANY($1::text[])', [dead]);
  return { success: res.successCount, failure: res.failureCount };
}
