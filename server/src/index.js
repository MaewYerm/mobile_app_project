import crypto from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import bcrypt from 'bcryptjs';
import cors from 'cors';
import express from 'express';
import jwt from 'jsonwebtoken';

import { openDatabase } from './db.js';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const DEFAULT_JWT_SECRET =
  process.env.JWT_SECRET || 'pocket-pig-dev-secret-change-in-prod';

/**
 * Builds the Pocket Pig Express app with Auth, Jars/Transactions CRUD, and
 * Online Notification Push (SSE real-time stream + inbox + optional FCM).
 */
export function createApp({
  dbPath = path.join(__dirname, '..', 'data', 'pocket_pig_server.db'),
  jwtSecret = DEFAULT_JWT_SECRET,
} = {}) {
  const db = openDatabase(dbPath);
  const app = express();

  app.use(cors());
  app.use(express.json());

  // Map<userId, Set<express.Response>> for live SSE online push notifications
  const sseClients = new Map();

  function broadcastOnlineNotification(userId, notification) {
    const clients = sseClients.get(userId);
    if (!clients || clients.size === 0) return;
    const payload = `event: notification\ndata: ${JSON.stringify(notification)}\n\n`;
    for (const res of clients) {
      try {
        res.write(payload);
      } catch {
        clients.delete(res);
      }
    }
  }

  function signToken(user) {
    return jwt.sign(
      {
        sub: user.id,
        username: user.username,
        email: user.email,
      },
      jwtSecret,
      { expiresIn: '30d' },
    );
  }

  function authMiddleware(req, res, next) {
    const header = req.headers.authorization || '';
    const queryToken = typeof req.query.token === 'string' ? req.query.token : '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : queryToken;

    if (!token) {
      return res.status(401).json({ error: 'กรุณาเข้าสู่ระบบก่อนใช้งาน (Missing token)' });
    }

    try {
      const decoded = jwt.verify(token, jwtSecret);
      const user = db
        .prepare(
          'SELECT id, username, email, display_name, deleted_carry_over, created_at FROM users WHERE id = ?',
        )
        .get(decoded.sub);
      if (!user) {
        return res.status(401).json({ error: 'ไม่พบบัญชีผู้ใช้' });
      }
      req.user = user;
      return next();
    } catch {
      return res.status(401).json({ error: 'Token ไม่ถูกต้องหรือหมดอายุ' });
    }
  }

  function formatJar(jarRow) {
    const txRows = db
      .prepare(
        `SELECT id, jar_id, type, amount, money_kind, money_label, reason_tag, note, timestamp
         FROM transactions
         WHERE jar_id = ?
         ORDER BY timestamp DESC`,
      )
      .all(jarRow.id);

    return {
      id: jarRow.id,
      name: jarRow.name,
      goalAmount: jarRow.goal_amount,
      category: jarRow.category,
      skinId: jarRow.skin_id,
      headwearId: jarRow.headwear_id,
      eyewearId: jarRow.eyewear_id,
      createdAt: jarRow.created_at,
      targetDate: jarRow.target_date,
      completedAt: jarRow.completed_at,
      isActive: Boolean(jarRow.is_active),
      sortOrder: jarRow.sort_order,
      notificationsEnabled: jarRow.notifications_enabled === undefined ? true : Boolean(jarRow.notifications_enabled),
      deadlineReminderEnabled: jarRow.deadline_reminder_enabled === undefined ? true : Boolean(jarRow.deadline_reminder_enabled),
      records: txRows.map((r) => ({
        id: r.id,
        type: r.type,
        amount: r.amount,
        moneyKind: r.money_kind,
        moneyLabel: r.money_label,
        reasonTag: r.reason_tag,
        note: r.note,
        timestamp: r.timestamp,
      })),
    };
  }

  // Health check
  app.get('/api/health', (_req, res) => {
    res.json({ status: 'ok', service: 'pocket-pig-server', timestamp: new Date().toISOString() });
  });

  // =========================================================================
  // 1. AUTHENTICATION (Register / Login / Profile)
  // =========================================================================

  app.post('/api/auth/register', async (req, res) => {
    const username = String(req.body?.username || '').trim();
    const email = String(req.body?.email || '').trim().toLowerCase();
    const password = String(req.body?.password || '');
    const displayName = String(req.body?.displayName || username).trim();

    if (username.length < 3) {
      return res.status(400).json({ error: 'ชื่อผู้ใช้ต้องมีอย่างน้อย 3 ตัวอักษร' });
    }
    if (!email.includes('@')) {
      return res.status(400).json({ error: 'รูปแบบอีเมลไม่ถูกต้อง' });
    }
    if (password.length < 6) {
      return res.status(400).json({ error: 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร' });
    }

    const existing = db
      .prepare('SELECT id FROM users WHERE lower(username) = lower(?) OR lower(email) = lower(?)')
      .get(username, email);
    if (existing) {
      return res.status(409).json({ error: 'ชื่อผู้ใช้หรืออีเมลนี้ถูกใช้งานแล้ว' });
    }

    const userId = `usr_${crypto.randomUUID().slice(0, 12)}`;
    const passwordHash = await bcrypt.hash(password, 10);
    const now = new Date().toISOString();

    db.prepare(
      `INSERT INTO users (id, username, email, display_name, password_hash, deleted_carry_over, created_at)
       VALUES (?, ?, ?, ?, ?, 0, ?)`,
    ).run(userId, username, email, displayName || username, passwordHash, now);

    // Seed a starter piggy bank jar for new members
    const starterJarId = `jar_${crypto.randomUUID().slice(0, 10)}`;
    db.prepare(
      `INSERT INTO jars (id, user_id, name, goal_amount, category, skin_id, headwear_id, eyewear_id, created_at, is_active, sort_order)
       VALUES (?, ?, 'กระปุกใบที่ 1', 1000, 'ออมทั่วไป', 'skin_pink', 'head_none', 'eye_none', ?, 1, 0)`,
    ).run(starterJarId, userId, now);

    // Seed a friendly welcome online notification
    const welcomeId = `noti_${crypto.randomUUID().slice(0, 10)}`;
    db.prepare(
      `INSERT INTO notifications (id, user_id, title, body, channel, is_read, created_at)
       VALUES (?, ?, ?, ?, 'online', 0, ?)`,
    ).run(
      welcomeId,
      userId,
      'ยินดีต้อนรับสู่ Pocket Pig! 🐷✨',
      `สวัสดีคุณ ${displayName || username} เริ่มหยอดกระปุกออมเงินกันเลย!`,
      now,
    );

    const user = {
      id: userId,
      username,
      email,
      displayName: displayName || username,
    };
    const token = signToken(user);

    return res.status(201).json({ token, user });
  });

  app.post('/api/auth/login', async (req, res) => {
    const identifier = String(req.body?.identifier || req.body?.email || req.body?.username || '').trim();
    const password = String(req.body?.password || '');

    if (!identifier || !password) {
      return res.status(400).json({ error: 'กรุณากรอกชื่อผู้ใช้/อีเมล และรหัสผ่าน' });
    }

    const row = db
      .prepare(
        `SELECT id, username, email, display_name, password_hash
         FROM users
         WHERE lower(email) = lower(?) OR lower(username) = lower(?)`,
      )
      .get(identifier, identifier);

    if (!row) {
      return res.status(401).json({ error: 'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง' });
    }

    const ok = await bcrypt.compare(password, row.password_hash);
    if (!ok) {
      return res.status(401).json({ error: 'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง' });
    }

    const user = {
      id: row.id,
      username: row.username,
      email: row.email,
      displayName: row.display_name,
    };
    const token = signToken(user);
    return res.json({ token, user });
  });

  app.get('/api/auth/me', authMiddleware, (req, res) => {
    res.json({
      user: {
        id: req.user.id,
        username: req.user.username,
        email: req.user.email,
        displayName: req.user.display_name,
      },
    });
  });

  // =========================================================================
  // 2. JARS & TRANSACTIONS CRUD
  // =========================================================================

  app.get('/api/jars', authMiddleware, (req, res) => {
    const rows = db
      .prepare('SELECT * FROM jars WHERE user_id = ? ORDER BY is_active DESC, sort_order ASC, created_at ASC')
      .all(req.user.id);

    res.json({
      deletedCarryOver: req.user.deleted_carry_over || 0,
      jars: rows.map(formatJar),
    });
  });

  app.post('/api/jars', authMiddleware, (req, res) => {
    const body = req.body || {};
    const id = String(body.id || `jar_${crypto.randomUUID().slice(0, 10)}`);
    const name = String(body.name || 'กระปุกใหม่').trim();
    const goalAmount = Math.max(1, Number.parseInt(String(body.goalAmount ?? 1000), 10) || 1000);
    const category = String(body.category || 'ออมทั่วไป').trim() || 'ออมทั่วไป';
    const skinId = String(body.skinId || 'skin_pink');
    const headwearId = String(body.headwearId || 'head_none');
    const eyewearId = String(body.eyewearId || 'eye_none');
    const createdAt = String(body.createdAt || new Date().toISOString());
    const targetDate = body.targetDate ? String(body.targetDate) : null;
    const completedAt = body.completedAt ? String(body.completedAt) : null;
    const isActive = body.isActive === false ? 0 : 1;
    const sortOrder = Number.parseInt(String(body.sortOrder ?? 0), 10) || 0;
    const notificationsEnabled = body.notificationsEnabled === false ? 0 : 1;
    const deadlineReminderEnabled = body.deadlineReminderEnabled === false ? 0 : 1;

    db.prepare(
      `INSERT OR REPLACE INTO jars (
         id, user_id, name, goal_amount, category, skin_id, headwear_id, eyewear_id,
         created_at, target_date, completed_at, is_active, sort_order,
         notifications_enabled, deadline_reminder_enabled
       ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    ).run(
      id,
      req.user.id,
      name,
      goalAmount,
      category,
      skinId,
      headwearId,
      eyewearId,
      createdAt,
      targetDate,
      completedAt,
      isActive,
      sortOrder,
      notificationsEnabled,
      deadlineReminderEnabled,
    );

    const jarRow = db.prepare('SELECT * FROM jars WHERE id = ? AND user_id = ?').get(id, req.user.id);
    return res.status(201).json({ jar: formatJar(jarRow) });
  });

  app.put('/api/jars/:id', authMiddleware, (req, res) => {
    const existing = db
      .prepare('SELECT * FROM jars WHERE id = ? AND user_id = ?')
      .get(req.params.id, req.user.id);

    if (!existing) {
      return res.status(404).json({ error: 'ไม่พบกระปุกที่ต้องการแก้ไข' });
    }

    const body = req.body || {};
    const name = body.name !== undefined ? String(body.name).trim() || existing.name : existing.name;
    const goalAmount =
      body.goalAmount !== undefined
        ? Math.max(1, Number.parseInt(String(body.goalAmount), 10) || existing.goal_amount)
        : existing.goal_amount;
    const category =
      body.category !== undefined ? String(body.category).trim() || existing.category : existing.category;
    const skinId = body.skinId !== undefined ? String(body.skinId) : existing.skin_id;
    const headwearId = body.headwearId !== undefined ? String(body.headwearId) : existing.headwear_id;
    const eyewearId = body.eyewearId !== undefined ? String(body.eyewearId) : existing.eyewear_id;
    const targetDate =
      body.clearTargetDate === true
        ? null
        : body.targetDate !== undefined
          ? (body.targetDate ? String(body.targetDate) : null)
          : existing.target_date;
    const completedAt =
      body.completedAt !== undefined
        ? (body.completedAt ? String(body.completedAt) : null)
        : existing.completed_at;
    const isActive =
      body.isActive !== undefined ? (body.isActive ? 1 : 0) : existing.is_active;
    const notificationsEnabled =
      body.notificationsEnabled !== undefined
        ? (body.notificationsEnabled ? 1 : 0)
        : (existing.notifications_enabled ?? 1);
    const deadlineReminderEnabled =
      body.deadlineReminderEnabled !== undefined
        ? (body.deadlineReminderEnabled ? 1 : 0)
        : (existing.deadline_reminder_enabled ?? 1);

    db.prepare(
      `UPDATE jars
       SET name = ?, goal_amount = ?, category = ?, skin_id = ?, headwear_id = ?, eyewear_id = ?,
           target_date = ?, completed_at = ?, is_active = ?,
           notifications_enabled = ?, deadline_reminder_enabled = ?
       WHERE id = ? AND user_id = ?`,
    ).run(
      name,
      goalAmount,
      category,
      skinId,
      headwearId,
      eyewearId,
      targetDate,
      completedAt,
      isActive,
      notificationsEnabled,
      deadlineReminderEnabled,
      req.params.id,
      req.user.id,
    );

    const updated = db
      .prepare('SELECT * FROM jars WHERE id = ? AND user_id = ?')
      .get(req.params.id, req.user.id);
    return res.json({ jar: formatJar(updated) });
  });

  app.delete('/api/jars/:id', authMiddleware, (req, res) => {
    const existing = db
      .prepare('SELECT * FROM jars WHERE id = ? AND user_id = ?')
      .get(req.params.id, req.user.id);

    if (!existing) {
      return res.status(404).json({ error: 'ไม่พบกระปุกที่ต้องการลบ' });
    }

    // Preserve cumulative deposit progress for wardrobe unlocks
    const depositSumRow = db
      .prepare(
        `SELECT COALESCE(SUM(amount), 0) AS total
         FROM transactions
         WHERE jar_id = ? AND type = 'deposit'`,
      )
      .get(req.params.id);
    const depositSum = Number(depositSumRow?.total || 0);

    db.prepare('DELETE FROM jars WHERE id = ? AND user_id = ?').run(req.params.id, req.user.id);
    if (depositSum > 0) {
      db.prepare('UPDATE users SET deleted_carry_over = deleted_carry_over + ? WHERE id = ?').run(
        depositSum,
        req.user.id,
      );
    }

    return res.json({ deleted: true, id: req.params.id, addedCarryOver: depositSum });
  });

  app.post('/api/jars/:id/transactions', authMiddleware, (req, res) => {
    const jar = db
      .prepare('SELECT * FROM jars WHERE id = ? AND user_id = ?')
      .get(req.params.id, req.user.id);
    if (!jar) {
      return res.status(404).json({ error: 'ไม่พบกระปุกสำหรับบันทึกรายการ' });
    }

    const body = req.body || {};
    const id = String(body.id || `tx_${crypto.randomUUID().slice(0, 10)}`);
    const type = body.type === 'withdrawal' ? 'withdrawal' : 'deposit';
    const amount = Number.parseInt(String(body.amount ?? 0), 10) || 0;
    const moneyKind = String(body.moneyKind || (type === 'withdrawal' ? 'banknote' : 'coin'));
    const moneyLabel = String(body.moneyLabel || `฿${amount}`);
    const reasonTag = body.reasonTag ? String(body.reasonTag) : null;
    const note = body.note ? String(body.note) : null;
    const timestamp = String(body.timestamp || new Date().toISOString());

    if (amount <= 0) {
      return res.status(400).json({ error: 'จำนวนเงินต้องมากกว่า 0 บาท' });
    }

    db.prepare(
      `INSERT OR REPLACE INTO transactions (
         id, jar_id, user_id, type, amount, money_kind, money_label, reason_tag, note, timestamp
       ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    ).run(
      id,
      jar.id,
      req.user.id,
      type,
      amount,
      moneyKind,
      moneyLabel,
      reasonTag,
      note,
      timestamp,
    );

    return res.status(201).json({
      transaction: {
        id,
        jarId: jar.id,
        type,
        amount,
        moneyKind,
        moneyLabel,
        reasonTag,
        note,
        timestamp,
      },
    });
  });

  app.delete('/api/transactions/:id', authMiddleware, (req, res) => {
    const result = db
      .prepare('DELETE FROM transactions WHERE id = ? AND user_id = ?')
      .run(req.params.id, req.user.id);

    if (result.changes === 0) {
      return res.status(404).json({ error: 'ไม่พบรายการที่ต้องการลบ' });
    }
    return res.json({ deleted: true, id: req.params.id });
  });

  // Bulk reset for user's jars when user clicks "ล้างทั้งหมด"
  app.delete('/api/jars', authMiddleware, (req, res) => {
    db.prepare('DELETE FROM jars WHERE user_id = ?').run(req.user.id);
    db.prepare('UPDATE users SET deleted_carry_over = 0 WHERE id = ?').run(req.user.id);
    res.json({ cleared: true });
  });

  // =========================================================================
  // 3. ONLINE NOTIFICATIONS (Inbox, Real-Time SSE Stream, Device Token, Send)
  // =========================================================================

  app.post('/api/notifications/device-token', authMiddleware, (req, res) => {
    const token = String(req.body?.token || '').trim();
    const platform = String(req.body?.platform || 'android').trim();
    if (!token) {
      return res.status(400).json({ error: 'Missing device token' });
    }
    db.prepare(
      `INSERT OR REPLACE INTO device_tokens (token, user_id, platform, updated_at)
       VALUES (?, ?, ?, ?)`,
    ).run(token, req.user.id, platform, new Date().toISOString());

    return res.json({ registered: true });
  });

  app.get('/api/notifications', authMiddleware, (req, res) => {
    const rows = db
      .prepare(
        `SELECT id, title, body, channel, is_read, created_at
         FROM notifications
         WHERE user_id = ?
         ORDER BY created_at DESC
         LIMIT 50`,
      )
      .all(req.user.id);

    res.json({
      notifications: rows.map((r) => ({
        id: r.id,
        title: r.title,
        body: r.body,
        channel: r.channel,
        isRead: Boolean(r.is_read),
        createdAt: r.created_at,
      })),
    });
  });

  app.post('/api/notifications/:id/read', authMiddleware, (req, res) => {
    db.prepare('UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?').run(
      req.params.id,
      req.user.id,
    );
    res.json({ ok: true });
  });

  app.get('/api/notifications/stream', authMiddleware, (req, res) => {
    res.setHeader('Content-Type', 'text/event-stream');
    res.setHeader('Cache-Control', 'no-cache');
    res.setHeader('Connection', 'keep-alive');
    res.flushHeaders?.();
    res.write(`event: connected\ndata: ${JSON.stringify({ userId: req.user.id })}\n\n`);

    if (!sseClients.has(req.user.id)) {
      sseClients.set(req.user.id, new Set());
    }
    sseClients.get(req.user.id).add(res);

    const keepAlive = setInterval(() => {
      try {
        res.write(': ping\n\n');
      } catch {
        clearInterval(keepAlive);
      }
    }, 25000);

    req.on('close', () => {
      clearInterval(keepAlive);
      sseClients.get(req.user.id)?.delete(res);
    });
  });

  app.post('/api/notifications/send', authMiddleware, (req, res) => {
    const title = String(req.body?.title || 'แจ้งเตือนจาก Pocket Pig 🐷').trim();
    const body = String(
      req.body?.body || 'อย่าลืมมาหยอดกระปุกออมเงินวันนี้นะ! น้องหมูรออยู่ 💗',
    ).trim();

    const notification = {
      id: `noti_${crypto.randomUUID().slice(0, 10)}`,
      title,
      body,
      channel: 'online',
      isRead: false,
      createdAt: new Date().toISOString(),
    };

    db.prepare(
      `INSERT INTO notifications (id, user_id, title, body, channel, is_read, created_at)
       VALUES (?, ?, ?, ?, 'online', 0, ?)`,
    ).run(notification.id, req.user.id, notification.title, notification.body, notification.createdAt);

    broadcastOnlineNotification(req.user.id, notification);

    return res.status(201).json({ notification });
  });

  return { app, db };
}

// Start standalone HTTP server when executed directly via `node src/index.js`
if (process.argv[1] && path.resolve(process.argv[1]) === __filename) {
  const port = Number.parseInt(process.env.PORT || '3000', 10);
  const { app } = createApp();
  app.listen(port, '0.0.0.0', () => {
    console.log(`Pocket Pig API Server running on http://0.0.0.0:${port}`);
  });
}
