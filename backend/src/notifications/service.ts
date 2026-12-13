import { getPool } from '../db/pool';

export type NotificationInput = {
  userId: string;
  type: string;
  title: string;
  body?: string | null;
  data?: Record<string, unknown>;
};

export const createNotification = async (
  input: NotificationInput,
): Promise<string> => {
  const result = await getPool().query(
    `INSERT INTO notifications
     (user_id, notification_type, title, body, data)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING id`,
    [
      input.userId,
      input.type,
      input.title,
      input.body ?? null,
      input.data ?? {},
    ],
  );

  return result.rows[0].id as string;
};

export const createNotifications = async (
  inputs: NotificationInput[],
): Promise<number> => {
  if (inputs.length === 0) return 0;

  const client = await getPool().connect();
  try {
    await client.query('BEGIN');

    for (const input of inputs) {
      await client.query(
        `INSERT INTO notifications
         (user_id, notification_type, title, body, data)
         VALUES ($1, $2, $3, $4, $5)`,
        [
          input.userId,
          input.type,
          input.title,
          input.body ?? null,
          input.data ?? {},
        ],
      );
    }

    await client.query('COMMIT');
    return inputs.length;
  } catch (error) {
    await client.query('ROLLBACK').catch(() => undefined);
    throw error;
  } finally {
    client.release();
  }
};
