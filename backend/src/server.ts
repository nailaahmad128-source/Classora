import Fastify from 'fastify';
import websocket from '@fastify/websocket';
import classroomRoutes from './classrooms/routes';
import learningRoutes from './learning/routes';
import chatRoutes from './chat/routes';
import realtimeRoutes from './realtime/routes';
import notificationRoutes from './notifications/routes';
import jwt from '@fastify/jwt';
import {
  createHmac,
  randomInt,
  timingSafeEqual,
} from 'node:crypto';
import { getPool, isDatabaseConfigured } from './db/pool';

const app = Fastify({ logger: true });

app.register(websocket);

app.register(jwt, {
  secret: process.env.JWT_SECRET ?? 'development-only-change-this-secret',
  sign: { expiresIn: '7d' },
});

app.register(classroomRoutes);
app.register(learningRoutes);
app.register(chatRoutes);
app.register(realtimeRoutes);
app.register(notificationRoutes);

app.get('/', async () => ({
  name: 'Classora API',
  message: 'Welcome to Classora',
  status: 'running',
}));

app.get('/health', async () => ({
  status: 'ok',
  service: 'classora-api',
  timestamp: new Date().toISOString(),
}));

app.get('/ready', async (_request, reply) => {
  if (!isDatabaseConfigured()) {
    return reply.code(503).send({
      status: 'not_ready',
      database: 'not_configured',
    });
  }

  try {
    await getPool().query('SELECT 1');
    return { status: 'ready', database: 'connected' };
  } catch {
    return reply.code(503).send({
      status: 'not_ready',
      database: 'unavailable',
    });
  }
});

const normalizePhone = (value: unknown): string | null => {
  if (typeof value !== 'string') return null;
  let phone = value.replace(/[\s()-]/g, '');

  if (/^03\d{9}$/.test(phone)) phone = `+92${phone.slice(1)}`;
  else if (/^3\d{9}$/.test(phone)) phone = `+92${phone}`;

  return /^\+[1-9]\d{7,14}$/.test(phone) ? phone : null;
};

const hashOtp = (phone: string, code: string): string =>
  createHmac('sha256', process.env.OTP_SECRET ?? 'development-otp-secret')
    .update(`${phone}:${code}`)
    .digest('hex');

const safeCompare = (a: string, b: string): boolean => {
  const left = Buffer.from(a, 'hex');
  const right = Buffer.from(b, 'hex');
  return left.length === right.length && timingSafeEqual(left, right);
};

app.post<{
  Body: { phoneNumber?: string; role?: string; displayName?: string };
}>('/auth/request-otp', async (request, reply) => {
  if (!isDatabaseConfigured()) {
    return reply.code(503).send({ error: 'Database is not configured' });
  }

  if (process.env.NODE_ENV === 'production') {
    return reply.code(503).send({
      error: 'SMS delivery is not configured yet',
    });
  }

  const phone = normalizePhone(request.body?.phoneNumber);
  const role = request.body?.role ?? 'student';
  const displayName = request.body?.displayName?.trim();

  if (!phone) {
    return reply.code(400).send({ error: 'A valid phone number is required' });
  }
  if (!['teacher', 'student'].includes(role)) {
    return reply.code(400).send({ error: 'Invalid account role' });
  }
  if (displayName && displayName.length > 100) {
    return reply.code(400).send({ error: 'Name must be 100 characters or fewer' });
  }

  try {
    const pool = getPool();
    const recent = await pool.query(
      `SELECT COUNT(*)::int AS count
       FROM otp_challenges
       WHERE phone_number = $1
       AND created_at > NOW() - INTERVAL '15 minutes'`,
      [phone],
    );

    if (recent.rows[0].count >= 5) {
      return reply.code(429).send({
        error: 'Too many OTP requests. Try again later.',
      });
    }

    const code = String(randomInt(100000, 1000000));
    const codeHash = hashOtp(phone, code);

    await pool.query(
      `UPDATE otp_challenges
       SET consumed_at = NOW()
       WHERE phone_number = $1 AND consumed_at IS NULL`,
      [phone],
    );

    await pool.query(
      `INSERT INTO otp_challenges
       (phone_number, code_hash, expires_at)
       VALUES ($1, $2, NOW() + INTERVAL '5 minutes')`,
      [phone, codeHash],
    );

    request.log.info(
      { phoneNumber: phone, otp: code },
      'Development OTP (do not use this mode in production)',
    );

    return reply.send({
      message: 'OTP generated for development. Check the backend server log.',
      expiresInSeconds: 300,
    });
  } catch (error) {
    request.log.error(error);
    return reply.code(500).send({ error: 'Could not create OTP' });
  }
});

app.post<{
  Body: {
    phoneNumber?: string;
    code?: string;
    role?: string;
    displayName?: string;
  };
}>('/auth/verify-otp', async (request, reply) => {
  if (!isDatabaseConfigured()) {
    return reply.code(503).send({ error: 'Database is not configured' });
  }

  const phone = normalizePhone(request.body?.phoneNumber);
  const code = request.body?.code;
  const role = request.body?.role ?? 'student';
  const displayName = request.body?.displayName?.trim();

  if (!phone || typeof code !== 'string' || !/^\d{6}$/.test(code)) {
    return reply.code(400).send({ error: 'Valid phone number and 6-digit OTP are required' });
  }
  if (!['teacher', 'student'].includes(role)) {
    return reply.code(400).send({ error: 'Invalid account role' });
  }
  if (displayName && displayName.length > 100) {
    return reply.code(400).send({ error: 'Name must be 100 characters or fewer' });
  }

  const client = await getPool().connect();

  try {
    await client.query('BEGIN');

    const result = await client.query(
      `SELECT id, code_hash, expires_at, attempts
       FROM otp_challenges
       WHERE phone_number = $1 AND consumed_at IS NULL
       ORDER BY created_at DESC
       LIMIT 1
       FOR UPDATE`,
      [phone],
    );

    if (result.rowCount === 0) {
      await client.query('ROLLBACK');
      return reply.code(400).send({ error: 'OTP not found. Request a new code.' });
    }

    const challenge = result.rows[0];

    if (challenge.attempts >= 5 || new Date(challenge.expires_at) <= new Date()) {
      await client.query(
        'UPDATE otp_challenges SET consumed_at = NOW() WHERE id = $1',
        [challenge.id],
      );
      await client.query('COMMIT');
      return reply.code(400).send({ error: 'OTP expired. Request a new code.' });
    }

    const submittedHash = hashOtp(phone, code);

    if (!safeCompare(challenge.code_hash, submittedHash)) {
      await client.query(
        'UPDATE otp_challenges SET attempts = attempts + 1 WHERE id = $1',
        [challenge.id],
      );
      await client.query('COMMIT');
      return reply.code(400).send({ error: 'Incorrect OTP' });
    }

    await client.query(
      'UPDATE otp_challenges SET consumed_at = NOW() WHERE id = $1',
      [challenge.id],
    );

    const userResult = await client.query(
      `INSERT INTO users (phone_number, role, is_phone_verified)
       VALUES ($1, $2, TRUE)
       ON CONFLICT (phone_number)
       DO UPDATE SET is_phone_verified = TRUE, updated_at = NOW()
       RETURNING id, phone_number, role, is_phone_verified`,
      [phone, role],
    );

    const user = userResult.rows[0];

    await client.query(
      `INSERT INTO profiles (user_id, display_name)
       VALUES ($1, $2)
       ON CONFLICT (user_id)
       DO UPDATE SET
         display_name = CASE
           WHEN $2::text IS NOT NULL AND $2::text <> ''
           THEN $2 ELSE profiles.display_name
         END,
         updated_at = NOW()`,
      [user.id, displayName ?? null],
    );

    const profileResult = await client.query(
      `SELECT display_name, avatar_url, bio, language_code
       FROM profiles WHERE user_id = $1`,
      [user.id],
    );

    await client.query('COMMIT');

    const token = app.jwt.sign({
      sub: user.id,
      phoneNumber: user.phone_number,
      role: user.role,
    });

    return reply.send({
      message: 'Phone verified successfully',
      token,
      user: {
        id: user.id,
        phoneNumber: user.phone_number,
        role: user.role,
        isPhoneVerified: user.is_phone_verified,
        profile: profileResult.rows[0],
      },
    });
  } catch (error) {
    await client.query('ROLLBACK').catch(() => undefined);
    request.log.error(error);
    return reply.code(500).send({ error: 'OTP verification failed' });
  } finally {
    client.release();
  }
});

app.get('/auth/me', {
  onRequest: [async (request, reply) => {
    try {
      await request.jwtVerify();
    } catch {
      return reply.code(401).send({ error: 'Authentication required' });
    }
  }],
}, async (request, reply) => {
  const payload = request.user as { sub?: string };

  if (!payload.sub || !isDatabaseConfigured()) {
    return reply.code(401).send({ error: 'Invalid session' });
  }

  try {
    const result = await getPool().query(
      `SELECT u.id, u.phone_number, u.role, u.is_phone_verified,
              p.display_name, p.avatar_url, p.bio, p.language_code
       FROM users u
       LEFT JOIN profiles p ON p.user_id = u.id
       WHERE u.id = $1 AND u.is_active = TRUE`,
      [payload.sub],
    );

    if (result.rowCount === 0) {
      return reply.code(404).send({ error: 'User not found' });
    }

    const user = result.rows[0];
    return {
      user: {
        id: user.id,
        phoneNumber: user.phone_number,
        role: user.role,
        isPhoneVerified: user.is_phone_verified,
        profile: {
          displayName: user.display_name,
          avatarUrl: user.avatar_url,
          bio: user.bio,
          languageCode: user.language_code,
        },
      },
    };
  } catch (error) {
    request.log.error(error);
    return reply.code(500).send({ error: 'Could not load user profile' });
  }
});

const start = async (): Promise<void> => {
  try {
    const port = Number(process.env.PORT ?? 3000);
    await app.listen({ host: '0.0.0.0', port });
  } catch (error) {
    app.log.error(error);
    process.exit(1);
  }
};

void start();
