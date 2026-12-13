import type {
  FastifyPluginAsync,
  FastifyRequest,
  FastifyReply,
} from 'fastify';
import { getPool, isDatabaseConfigured } from '../db/pool';

type AuthUser = { sub?: string };

const currentUser = (request: FastifyRequest): AuthUser =>
  request.user as AuthUser;

const authenticate = async (
  request: FastifyRequest,
  reply: FastifyReply,
): Promise<void> => {
  try {
    await request.jwtVerify();
  } catch {
    await reply.code(401).send({ error: 'Authentication required' });
  }
};

const databaseReady = async (reply: FastifyReply): Promise<boolean> => {
  if (!isDatabaseConfigured()) {
    await reply.code(503).send({ error: 'Database is not configured' });
    return false;
  }
  return true;
};

const notificationRoutes: FastifyPluginAsync = async (app) => {
  // List notifications and unread count.
  app.get<{
    Querystring: { limit?: string; before?: string; unreadOnly?: string };
  }>('/notifications', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    const limit = Math.min(Math.max(Number(request.query.limit) || 30, 1), 100);
    const before = request.query.before ?? null;
    const unreadOnly = request.query.unreadOnly === 'true';

    if (before && Number.isNaN(Date.parse(before))) {
      return reply.code(400).send({ error: 'Invalid before timestamp' });
    }

    try {
      const [items, count] = await Promise.all([
        getPool().query(
          `SELECT id, notification_type, title, body, data,
                  read_at, created_at
           FROM notifications
           WHERE user_id = $1
             AND ($2::timestamptz IS NULL OR created_at < $2::timestamptz)
             AND ($3::boolean = FALSE OR read_at IS NULL)
           ORDER BY created_at DESC
           LIMIT $4`,
          [user.sub, before, unreadOnly, limit],
        ),
        getPool().query(
          `SELECT COUNT(*)::int AS unread_count
           FROM notifications
           WHERE user_id = $1 AND read_at IS NULL`,
          [user.sub],
        ),
      ]);

      return {
        notifications: items.rows,
        unreadCount: count.rows[0].unread_count,
        hasMore: items.rowCount === limit,
      };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load notifications' });
    }
  });

  // Get unread notification count.
  app.get('/notifications/unread-count', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `SELECT COUNT(*)::int AS count
         FROM notifications WHERE user_id = $1 AND read_at IS NULL`,
        [user.sub],
      );
      return { unreadCount: result.rows[0].count };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not count notifications' });
    }
  });

  // Mark one notification as read.
  app.patch<{
    Params: { notificationId: string };
  }>('/notifications/:notificationId/read', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `UPDATE notifications
         SET read_at = COALESCE(read_at, NOW())
         WHERE id = $1 AND user_id = $2
         RETURNING id, read_at`,
        [request.params.notificationId, user.sub],
      );

      if (result.rowCount === 0) {
        return reply.code(404).send({ error: 'Notification not found' });
      }

      return { message: 'Notification marked as read', notification: result.rows[0] };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not update notification' });
    }
  });

  // Mark all notifications as read.
  app.post('/notifications/read-all', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `UPDATE notifications SET read_at = NOW()
         WHERE user_id = $1 AND read_at IS NULL`,
        [user.sub],
      );
      return {
        message: 'All notifications marked as read',
        updatedCount: result.rowCount ?? 0,
      };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not update notifications' });
    }
  });

  // Delete one notification belonging to current user.
  app.delete<{
    Params: { notificationId: string };
  }>('/notifications/:notificationId', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `DELETE FROM notifications
         WHERE id = $1 AND user_id = $2 RETURNING id`,
        [request.params.notificationId, user.sub],
      );

      if (result.rowCount === 0) {
        return reply.code(404).send({ error: 'Notification not found' });
      }
      return { message: 'Notification deleted' };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not delete notification' });
    }
  });

  // Register or update a push token for current user.
  app.post<{
    Body: { platform?: string; pushToken?: string };
  }>('/notifications/devices', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    const platform = request.body?.platform;
    const pushToken = request.body?.pushToken?.trim();

    if (!['android', 'ios', 'web'].includes(platform ?? '')) {
      return reply.code(400).send({ error: 'Platform must be android, ios or web' });
    }
    if (!pushToken || pushToken.length > 4096) {
      return reply.code(400).send({ error: 'A valid push token is required' });
    }

    try {
      const updated = await getPool().query(
        `UPDATE devices
         SET platform = $3, last_seen_at = NOW()
         WHERE user_id = $1 AND push_token = $2
         RETURNING id, platform, last_seen_at`,
        [user.sub, pushToken, platform],
      );

      if (updated.rowCount && updated.rowCount > 0) {
        return { message: 'Device updated', device: updated.rows[0] };
      }

      const inserted = await getPool().query(
        `INSERT INTO devices (user_id, platform, push_token, last_seen_at)
         VALUES ($1, $2, $3, NOW())
         RETURNING id, platform, last_seen_at`,
        [user.sub, platform, pushToken],
      );

      return reply.code(201).send({
        message: 'Device registered',
        device: inserted.rows[0],
      });
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not register device' });
    }
  });

  // Remove a registered device token.
  app.delete<{
    Body: { pushToken?: string };
  }>('/notifications/devices', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    const pushToken = request.body?.pushToken?.trim();
    if (!pushToken) {
      return reply.code(400).send({ error: 'pushToken is required' });
    }

    try {
      const result = await getPool().query(
        `DELETE FROM devices
         WHERE user_id = $1 AND push_token = $2
         RETURNING id`,
        [user.sub, pushToken],
      );
      return { message: 'Device unregistered', removed: (result.rowCount ?? 0) > 0 };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not unregister device' });
    }
  });
};

export default notificationRoutes;
