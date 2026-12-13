import type { FastifyPluginAsync } from 'fastify';
import type { WebSocket } from 'ws';
import { getPool, isDatabaseConfigured } from '../db/pool';

type AuthUser = { sub?: string };

type ClientEvent = {
  type?: string;
  conversationId?: string;
  body?: string;
  attachmentUrl?: string;
  messageType?: string;
};

const sockets = new Map<string, Set<WebSocket>>();

const send = (socket: WebSocket, data: unknown): void => {
  if (socket.readyState === 1) {
    socket.send(JSON.stringify(data));
  }
};

const sendToUser = (userId: string, data: unknown): boolean => {
  const userSockets = sockets.get(userId);
  if (!userSockets) return false;

  let delivered = false;
  for (const socket of userSockets) {
    if (socket.readyState === 1) {
      send(socket, data);
      delivered = true;
    }
  }
  return delivered;
};

const broadcastToMembers = async (
  conversationId: string,
  data: unknown,
  exceptUserId?: string,
): Promise<boolean> => {
  const result = await getPool().query(
    `SELECT user_id FROM conversation_members
     WHERE conversation_id = $1`,
    [conversationId],
  );

  let delivered = false;
  for (const row of result.rows) {
    if (row.user_id === exceptUserId) continue;
    if (sendToUser(row.user_id, data)) delivered = true;
  }
  return delivered;
};

const realtimeRoutes: FastifyPluginAsync = async (app) => {
  app.get('/realtime', {
    websocket: true,
    preValidation: async (request, reply) => {
      if (!isDatabaseConfigured()) {
        return reply.code(503).send({ error: 'Database is not configured' });
      }

      try {
        await request.jwtVerify();
      } catch {
        return reply.code(401).send({ error: 'Valid Bearer token required' });
      }
    },
  }, (socket, request) => {
    const user = request.user as AuthUser;
    const userId = user.sub;

    if (!userId) {
      socket.close(1008, 'Invalid authentication');
      return;
    }

    const existing = sockets.get(userId) ?? new Set<WebSocket>();
    existing.add(socket);
    sockets.set(userId, existing);

    send(socket, {
      type: 'connected',
      userId,
      message: 'Classora real-time connection established',
    });

    // Notify connected users that this user is online.
    for (const [otherId] of sockets) {
      if (otherId !== userId) {
        sendToUser(otherId, { type: 'presence', userId, status: 'online' });
      }
    }

    socket.on('message', (raw) => {
      void (async () => {
        let event: ClientEvent;

        try {
          event = JSON.parse(raw.toString()) as ClientEvent;
        } catch {
          send(socket, { type: 'error', error: 'Invalid JSON message' });
          return;
        }

        const conversationId = event.conversationId;

        if (event.type === 'ping') {
          send(socket, { type: 'pong', timestamp: new Date().toISOString() });
          return;
        }

        if (!conversationId) {
          send(socket, { type: 'error', error: 'conversationId is required' });
          return;
        }

        const membership = await getPool().query(
          `SELECT 1 FROM conversation_members
           WHERE conversation_id = $1 AND user_id = $2`,
          [conversationId, userId],
        );

        if (membership.rowCount === 0) {
          send(socket, { type: 'error', error: 'Conversation access denied' });
          return;
        }

        if (event.type === 'message') {
          const body = typeof event.body === 'string' ? event.body.trim() : '';
          const attachmentUrl = typeof event.attachmentUrl === 'string'
            ? event.attachmentUrl.trim()
            : '';
          const messageType = event.messageType ?? 'text';

          if (!['text', 'image', 'file'].includes(messageType)) {
            send(socket, { type: 'error', error: 'Invalid messageType' });
            return;
          }

          if (!body && !attachmentUrl) {
            send(socket, { type: 'error', error: 'Message body or attachmentUrl is required' });
            return;
          }

          if (body.length > 10000 || attachmentUrl.length > 2048) {
            send(socket, { type: 'error', error: 'Message content is too long' });
            return;
          }

          const result = await getPool().query(
            `INSERT INTO messages
             (conversation_id, sender_id, message_type, body, attachment_url)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING id, conversation_id, sender_id, message_type,
                       body, attachment_url, created_at`,
            [conversationId, userId, messageType, body || null, attachmentUrl || null],
          );

          await getPool().query(
            'UPDATE conversations SET updated_at = NOW() WHERE id = $1',
            [conversationId],
          );

          const message = result.rows[0];
          const delivered = await broadcastToMembers(
            conversationId,
            { type: 'message', message },
          );

          send(socket, {
            type: 'message_sent',
            messageId: message.id,
            deliveredToOnlineMembers: delivered,
          });

          if (delivered) {
            send(socket, {
              type: 'delivery',
              messageId: message.id,
              status: 'delivered_to_online_members',
            });
          }
          return;
        }

        if (event.type === 'typing') {
          await broadcastToMembers(
            conversationId,
            { type: 'typing', conversationId, userId, isTyping: true },
            userId,
          );
          return;
        }

        if (event.type === 'stop_typing') {
          await broadcastToMembers(
            conversationId,
            { type: 'typing', conversationId, userId, isTyping: false },
            userId,
          );
          return;
        }

        if (event.type === 'read') {
          const result = await getPool().query(
            `UPDATE conversation_members
             SET last_read_at = NOW()
             WHERE conversation_id = $1 AND user_id = $2
             RETURNING last_read_at`,
            [conversationId, userId],
          );

          await broadcastToMembers(
            conversationId,
            {
              type: 'read',
              conversationId,
              userId,
              lastReadAt: result.rows[0]?.last_read_at,
            },
            userId,
          );
          return;
        }

        send(socket, { type: 'error', error: 'Unknown event type' });
      })().catch((error: unknown) => {
        request.log.error(error);
        send(socket, { type: 'error', error: 'Could not process real-time event' });
      });
    });

    socket.on('close', () => {
      const userSockets = sockets.get(userId);
      if (!userSockets) return;

      userSockets.delete(socket);

      if (userSockets.size === 0) {
        sockets.delete(userId);

        for (const [otherId] of sockets) {
          sendToUser(otherId, {
            type: 'presence',
            userId,
            status: 'offline',
          });
        }
      }
    });

    socket.on('error', (error) => {
      request.log.warn({ error, userId }, 'WebSocket connection error');
    });
  });
};

export default realtimeRoutes;
