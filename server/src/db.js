import pg from 'pg';

// NUMERIC → number (ราคา/ยอดเงินในตัวอย่างนี้ไม่เกินช่วงของ double)
pg.types.setTypeParser(1700, (v) => (v === null ? null : Number(v)));

export const pool = new pg.Pool({
  connectionString: process.env.DATABASE_URL,
  max: 10,
});

/** query สั้น ๆ: const { rows } = await q('SELECT ...', [a, b]) */
export const q = (text, params) => pool.query(text, params);

/** ทำหลายคำสั่งใน transaction เดียว */
export async function tx(fn) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}
