import express from 'express';
import cors from 'cors';
import { HttpError } from './util.js';
import authRoutes from './routes/auth.js';
import shopRoutes from './routes/shops.js';
import loyaltyRoutes from './routes/loyalty.js';
import itemRoutes from './routes/items.js';
import meRoutes from './routes/me.js';
import adminRoutes from './routes/admin.js';
import demoRoutes from './routes/demo.js';
import pageRoutes from './routes/pages.js';

export function createApp() {
  const app = express();
  app.set('trust proxy', 1); // อยู่หลัง Nginx
  const origins = (process.env.CORS_ORIGINS || '*').split(',').map((s) => s.trim());
  app.use(cors({ origin: origins.includes('*') ? true : origins }));
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (req, res) => res.json({ ok: true, time: new Date().toISOString() }));
  app.use('/images', express.static(new URL('../public/images', import.meta.url).pathname, { maxAge: '7d' }));

  app.use('/api/auth', authRoutes);
  app.use('/api/shops', shopRoutes);
  app.use('/api/shops', loyaltyRoutes);
  app.use('/api', itemRoutes);
  app.use('/api/me', meRoutes);
  app.use('/api/admin', adminRoutes);
  app.use('/api/demo', demoRoutes);
  app.use('/', pageRoutes);

  app.use('/api', (req, res) => res.status(404).json({ message: `ไม่พบ ${req.method} ${req.originalUrl}` }));

  // error handler กลาง: ทุก error ตอบเป็น JSON { message }
  // eslint-disable-next-line no-unused-vars
  app.use((err, req, res, next) => {
    if (err instanceof HttpError) return res.status(err.status).json({ message: err.message, ...err.extra });
    if (err.type === 'entity.parse.failed') return res.status(400).json({ message: 'JSON ไม่ถูกต้อง' });
    console.error(err);
    res.status(500).json({ message: 'เกิดข้อผิดพลาดที่ server' });
  });
  return app;
}
