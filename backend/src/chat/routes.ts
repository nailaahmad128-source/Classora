import type { FastifyPluginAsync, FastifyRequest, FastifyReply } from 'fastify';
import { getPool, isDatabaseConfigured } from '../db/pool';

type AuthUser = { sub?: string; role?: string };
const userOf = (request: FastifyRequest): AuthUser =>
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

const isMember = async (conversationId: string, userId: string): Promise<boolean> => {
  const result = await getPool().query(
    `SELECT 1 FROM conversation_members
     WHERE conversation_id = $1 AND user_id = $2`,
    [conversationId, userId],
  );
  return (result.rowCount ?? 0) > 0;
};

const chatRoutes: FastifyPluginAsync = async (app) => {
  // Create or retrieve a one-to-one conversation.
  app.post<{
    Body: { userId?: string };
  }>('/conversations/direct', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    const otherId = request.body?.userId;

    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (!otherId || otherId === user.sub) {
      return reply.code(400).send({ error: 'A different userId is required' });
    }

    const client = await getPool().connect();
    try {
      await client.query('BEGIN');
      const pair = [user.sub, otherId].sort();
      await client.query(
        'SELECT pg_advisory_xact_lock(hashtext($1))',
        [`classora-direct:${pair[0]}:${pair[1]}`],
      );

      const target = await client.query(
        'SELECT id FROM users WHERE id = $1 AND is_active = TRUE',
        [otherId],
      );
      if (target.rowCount === 0) {
        await client.query('ROLLBACK');
        return reply.code(404).send({ error: 'User not found' });
      }

      const existing = await client.query(
        `SELECT c.id
         FROM conversations c
         JOIN conversation_members a ON a.conversation_id = c.id
         JOIN conversation_members b ON b.conversation_id = c.id
         WHERE c.conversation_type = 'direct'
           AND c.classroom_id IS NULL
           AND a.user_id = $1 AND b.user_id = $2
           AND (SELECT COUNT(*) FROM conversation_members x
                WHERE x.conversation_id = c.id) = 2
         LIMIT 1`,
        [user.sub, otherId],
      );

      if (existing.rowCount) {
        await client.query('COMMIT');
        return {
          conversationId: existing.rows[0].id,
          existing: true,
        };
      }

      const created = await client.query(
        `INSERT INTO conversations (conversation_type, created_by)
         VALUES ('direct', $1) RETURNING id, created_at`,
        [user.sub],
      );
      const conversationId = created.rows[0].id;

      await client.query(
        `INSERT INTO conversation_members (conversation_id, user_id)
         VALUES ($1, $2), ($1, $3)`,
        [conversationId, user.sub, otherId],
      );

      await client.query('COMMIT');
      return reply.code(201).send({
        conversationId,
        existing: false,
        createdAt: created.rows[0].created_at,
      });
    } catch (error) {
      await client.query('ROLLBACK').catch(() => undefined);
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not create direct conversation' });
    } finally {
      client.release();
    }
  });

  // Create a group for all members of a teacher-owned classroom.
  app.post<{
    Body: { classroomId?: string; title?: string };
  }>('/conversations/group', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    const classroomId = request.body?.classroomId;
    const title = request.body?.title?.trim();

    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (user.role !== 'teacher' && user.role !== 'admin') {
      return reply.code(403).send({ error: 'Only teachers can create classroom groups' });
    }
    if (!classroomId) return reply.code(400).send({ error: 'classroomId is required' });
    if (title && title.length > 120) {
      return reply.code(400).send({ error: 'Group title must be 120 characters or fewer' });
    }

    const client = await getPool().connect();
    try {
      await client.query('BEGIN');
      const classroom = await client.query(
        `SELECT id, name FROM classrooms
         WHERE id = $1 AND teacher_id = $2 AND is_active = TRUE
         FOR UPDATE`,
        [classroomId, user.sub],
      );
      if (classroom.rowCount === 0) {
        await client.query('ROLLBACK');
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }

      const created = await client.query(
        `INSERT INTO conversations
         (conversation_type, title, created_by, classroom_id)
         VALUES ('group', $1, $2, $3)
         RETURNING id, title, created_at`,
        [title || classroom.rows[0].name, user.sub, classroomId],
      );
      const conversationId = created.rows[0].id;

      await client.query(
        `INSERT INTO conversation_members (conversation_id, user_id)
         SELECT $1, $2
         UNION
         SELECT $1, student_id
         FROM classroom_members WHERE classroom_id = $3
         ON CONFLICT DO NOTHING`,
        [conversationId, user.sub, classroomId],
      );

      await client.query('COMMIT');
      return reply.code(201).send({
        message: 'Classroom group created',
        conversation: created.rows[0],
      });
    } catch (error) {
      await client.query('ROLLBACK').catch(() => undefined);
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not create group conversation' });
    } finally {
      client.release();
    }
  });

  // List conversations for current user.
  app.get('/conversations', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `SELECT c.id, c.conversation_type, c.title, c.classroom_id,
                c.created_at, c.updated_at,
                latest.id AS last_message_id,
                latest.body AS last_message,
                latest.message_type AS last_message_type,
                latest.sender_id AS last_sender_id,
                latest.created_at AS last_message_at,
                (SELECT COUNT(*)::int FROM messages unread
                 WHERE unread.conversation_id = c.id
                   AND unread.sender_id <> $1
                   AND unread.deleted_at IS NULL
                   AND (cm.last_read_at IS NULL OR unread.created_at > cm.last_read_at)
                ) AS unread_count,
                CASE WHEN c.conversation_type = 'direct' THEN (
                  SELECT p.display_name FROM conversation_members other_member
                  LEFT JOIN profiles p ON p.user_id = other_member.user_id
                  WHERE other_member.conversation_id = c.id
                    AND other_member.user_id <> $1 LIMIT 1
                ) ELSE NULL END AS other_display_name
         FROM conversation_members cm
         JOIN conversations c ON c.id = cm.conversation_id
         LEFT JOIN LATERAL (
           SELECT m.id, m.body, m.message_type, m.sender_id, m.created_at
           FROM messages m
           WHERE m.conversation_id = c.id
           ORDER BY m.created_at DESC LIMIT 1
         ) latest ON TRUE
         WHERE cm.user_id = $1
         ORDER BY COALESCE(latest.created_at, c.created_at) DESC`,
        [user.sub],
      );
      return { conversations: result.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load conversations' });
    }
  });

  // List messages using before cursor and bounded page size.
  app.get<{
    Params: { conversationId: string };
    Querystring: { before?: string; limit?: string };
  }>('/conversations/:conversationId/messages', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    const limit = Math.min(Math.max(Number(request.query.limit) || 30, 1), 100);
    const before = request.query.before ?? null;
    if (before && Number.isNaN(Date.parse(before))) {
      return reply.code(400).send({ error: 'Invalid before timestamp' });
    }

    try {
      if (!(await isMember(request.params.conversationId, user.sub))) {
        return reply.code(404).send({ error: 'Conversation not found or access denied' });
      }

      const result = await getPool().query(
        `SELECT m.id, m.conversation_id, m.sender_id,
                p.display_name AS sender_name,
                m.message_type,
                CASE WHEN m.deleted_at IS NULL THEN m.body ELSE NULL END AS body,
                CASE WHEN m.deleted_at IS NULL THEN m.attachment_url ELSE NULL END AS attachment_url,
                m.created_at, m.edited_at, m.deleted_at
         FROM messages m
         LEFT JOIN profiles p ON p.user_id = m.sender_id
         WHERE m.conversation_id = $1
           AND ($2::timestamptz IS NULL OR m.created_at < $2::timestamptz)
         ORDER BY m.created_at DESC
         LIMIT $3`,
        [request.params.conversationId, before, limit],
      );
      return {
        messages: result.rows.reverse(),
        hasMore: result.rowCount === limit,
      };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load messages' });
    }
  });

  // Send a message.
  app.post<{
    Params: { conversationId: string };
    Body: { body?: string; attachmentUrl?: string; messageType?: string };
  }>('/conversations/:conversationId/messages', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    const body = request.body?.body?.trim();
    const attachmentUrl = request.body?.attachmentUrl?.trim();
    const messageType = request.body?.messageType ?? 'text';

    if (!['text', 'image', 'file'].includes(messageType)) {
      return reply.code(400).send({ error: 'Invalid messageType' });
    }
    if (!body && !attachmentUrl) {
      return reply.code(400).send({ error: 'Message body or attachmentUrl is required' });
    }
    if (body && body.length > 10000) {
      return reply.code(400).send({ error: 'Message is too long' });
    }
    if (attachmentUrl && attachmentUrl.length > 2048) {
      return reply.code(400).send({ error: 'Attachment URL is too long' });
    }

    try {
      if (!(await isMember(request.params.conversationId, user.sub))) {
        return reply.code(404).send({ error: 'Conversation not found or access denied' });
      }
      const result = await getPool().query(
        `INSERT INTO messages
         (conversation_id, sender_id, message_type, body, attachment_url)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, conversation_id, sender_id, message_type,
                   body, attachment_url, created_at`,
        [request.params.conversationId, user.sub, messageType, body ?? null, attachmentUrl ?? null],
      );
      await getPool().query(
        'UPDATE conversations SET updated_at = NOW() WHERE id = $1',
        [request.params.conversationId],
      );
      return reply.code(201).send({ message: result.rows[0] });
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not send message' });
    }
  });

  // Edit own message.
  app.patch<{
    Params: { conversationId: string; messageId: string };
    Body: { body?: string };
  }>('/conversations/:conversationId/messages/:messageId', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    const body = request.body?.body?.trim();

    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (!body || body.length > 10000) {
      return reply.code(400).send({ error: 'Message body is required (maximum 10000 characters)' });
    }

    try {
      const result = await getPool().query(
        `UPDATE messages
         SET body = $1, edited_at = NOW()
         WHERE id = $2 AND conversation_id = $3
           AND sender_id = $4 AND deleted_at IS NULL
           AND message_type = 'text'
         RETURNING id, body, edited_at`,
        [body, request.params.messageId, request.params.conversationId, user.sub],
      );
      if (result.rowCount === 0) {
        return reply.code(404).send({ error: 'Message not found or cannot be edited' });
      }
      return { message: result.rows[0] };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not edit message' });
    }
  });

  // Soft-delete own message.
  app.delete<{
    Params: { conversationId: string; messageId: string };
  }>('/conversations/:conversationId/messages/:messageId', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `UPDATE messages
         SET deleted_at = NOW(), body = NULL, attachment_url = NULL
         WHERE id = $1 AND conversation_id = $2
           AND sender_id = $3 AND deleted_at IS NULL
         RETURNING id`,
        [request.params.messageId, request.params.conversationId, user.sub],
      );
      if (result.rowCount === 0) {
        return reply.code(404).send({ error: 'Message not found or cannot be deleted' });
      }
      return { message: 'Message deleted' };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not delete message' });
    }
  });

  // Mark conversation as read.
  app.post<{
    Params: { conversationId: string };
  }>('/conversations/:conversationId/read', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = userOf(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      const result = await getPool().query(
        `UPDATE conversation_members
         SET last_read_at = NOW()
         WHERE conversation_id = $1 AND user_id = $2
         RETURNING last_read_at`,
        [request.params.conversationId, user.sub],
      );
      if (result.rowCount === 0) {
        return reply.code(404).send({ error: 'Conversation not found or access denied' });
      }
      return { message: 'Conversation marked as read', lastReadAt: result.rows[0].last_read_at };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not mark conversation as read' });
    }
  });
};

export default chatRoutes;
