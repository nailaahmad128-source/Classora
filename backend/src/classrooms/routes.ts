import type { FastifyPluginAsync, FastifyRequest, FastifyReply } from 'fastify';
import { randomBytes } from 'node:crypto';
import { getPool, isDatabaseConfigured } from '../db/pool';

type AuthUser = {
  sub?: string;
  role?: string;
};

const getUser = (request: FastifyRequest): AuthUser =>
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

const requireDatabase = async (
  reply: FastifyReply,
): Promise<boolean> => {
  if (!isDatabaseConfigured()) {
    await reply.code(503).send({ error: 'Database is not configured' });
    return false;
  }
  return true;
};

const makeJoinCode = (): string =>
  randomBytes(6).toString('hex').toUpperCase();

const classroomRoutes: FastifyPluginAsync = async (app) => {
  app.post<{
    Body: { name?: string; description?: string };
  }>('/classrooms', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }
    if (user.role !== 'teacher' && user.role !== 'admin') {
      return reply.code(403).send({ error: 'Only teachers can create classrooms' });
    }

    const name = request.body?.name?.trim();
    const description = request.body?.description?.trim() || null;

    if (!name || name.length > 120) {
      return reply.code(400).send({
        error: 'Class name is required and must be 120 characters or fewer',
      });
    }
    if (description && description.length > 1000) {
      return reply.code(400).send({
        error: 'Description must be 1000 characters or fewer',
      });
    }

    try {
      const result = await getPool().query(
        `INSERT INTO classrooms (name, description, teacher_id, join_code)
         VALUES ($1, $2, $3, $4)
         RETURNING id, name, description, teacher_id, join_code,
                   is_active, created_at`,
        [name, description, user.sub, makeJoinCode()],
      );

      return reply.code(201).send({
        message: 'Classroom created successfully',
        classroom: result.rows[0],
      });
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not create classroom' });
    }
  });

  app.post<{
    Body: { joinCode?: string };
  }>('/classrooms/join', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }
    if (user.role !== 'student') {
      return reply.code(403).send({ error: 'Only student accounts can join using a code' });
    }

    const joinCode = request.body?.joinCode?.trim().toUpperCase();
    if (!joinCode || !/^[A-F0-9]{12}$/.test(joinCode)) {
      return reply.code(400).send({ error: 'A valid 12-character join code is required' });
    }

    const client = await getPool().connect();
    try {
      await client.query('BEGIN');

      const classroom = await client.query(
        `SELECT id, name, description, teacher_id, join_code
         FROM classrooms
         WHERE join_code = $1 AND is_active = TRUE
         FOR UPDATE`,
        [joinCode],
      );

      if (classroom.rowCount === 0) {
        await client.query('ROLLBACK');
        return reply.code(404).send({ error: 'Classroom not found or inactive' });
      }

      const membership = await client.query(
        `INSERT INTO classroom_members (classroom_id, student_id)
         VALUES ($1, $2)
         ON CONFLICT DO NOTHING
         RETURNING classroom_id`,
        [classroom.rows[0].id, user.sub],
      );

      await client.query('COMMIT');

      if (membership.rowCount === 0) {
        return reply.code(409).send({ error: 'You are already a member of this classroom' });
      }

      return reply.code(201).send({
        message: 'Joined classroom successfully',
        classroom: classroom.rows[0],
      });
    } catch (error) {
      await client.query('ROLLBACK').catch(() => undefined);
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not join classroom' });
    } finally {
      client.release();
    }
  });

  app.get('/classrooms', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }

    try {
      const result = await getPool().query(
        `SELECT c.id, c.name, c.description, c.teacher_id,
                c.join_code, c.is_active, c.created_at,
                COUNT(cm.student_id)::int AS student_count,
                CASE WHEN c.teacher_id = $1
                     THEN 'teacher' ELSE 'student' END AS membership_role
         FROM classrooms c
         LEFT JOIN classroom_members cm ON cm.classroom_id = c.id
         WHERE c.teacher_id = $1
            OR EXISTS (
              SELECT 1 FROM classroom_members mine
              WHERE mine.classroom_id = c.id AND mine.student_id = $1
            )
         GROUP BY c.id
         ORDER BY c.created_at DESC`,
        [user.sub],
      );

      return { classrooms: result.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load classrooms' });
    }
  });

  app.get<{
    Params: { classroomId: string };
  }>('/classrooms/:classroomId', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }

    try {
      const result = await getPool().query(
        `SELECT c.id, c.name, c.description, c.teacher_id,
                c.join_code, c.is_active, c.created_at,
                COUNT(cm.student_id)::int AS student_count
         FROM classrooms c
         LEFT JOIN classroom_members cm ON cm.classroom_id = c.id
         WHERE c.id = $1
           AND (
             c.teacher_id = $2 OR EXISTS (
               SELECT 1 FROM classroom_members mine
               WHERE mine.classroom_id = c.id AND mine.student_id = $2
             )
           )
         GROUP BY c.id`,
        [request.params.classroomId, user.sub],
      );

      if (result.rowCount === 0) {
        return reply.code(404).send({
          error: 'Classroom not found or you do not have access',
        });
      }

      return { classroom: result.rows[0] };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load classroom' });
    }
  });

  app.get<{
    Params: { classroomId: string };
  }>('/classrooms/:classroomId/members', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }

    try {
      const access = await getPool().query(
        `SELECT 1 FROM classrooms c
         WHERE c.id = $1 AND (
           c.teacher_id = $2 OR EXISTS (
             SELECT 1 FROM classroom_members mine
             WHERE mine.classroom_id = c.id AND mine.student_id = $2
           )
         )`,
        [request.params.classroomId, user.sub],
      );

      if (access.rowCount === 0) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }

      const members = await getPool().query(
        `SELECT u.id, u.phone_number, u.role, p.display_name,
                cm.joined_at
         FROM classroom_members cm
         JOIN users u ON u.id = cm.student_id
         LEFT JOIN profiles p ON p.user_id = u.id
         WHERE cm.classroom_id = $1
         ORDER BY cm.joined_at ASC`,
        [request.params.classroomId],
      );

      return { members: members.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load classroom members' });
    }
  });

  app.post<{
    Params: { classroomId: string };
    Body: { studentId?: string };
  }>('/classrooms/:classroomId/members', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }
    if (user.role !== 'teacher' && user.role !== 'admin') {
      return reply.code(403).send({ error: 'Only teachers can add members' });
    }

    const studentId = request.body?.studentId;
    if (!studentId) {
      return reply.code(400).send({ error: 'Student ID is required' });
    }

    const client = await getPool().connect();
    try {
      await client.query('BEGIN');

      const classroom = await client.query(
        `SELECT id FROM classrooms
         WHERE id = $1 AND teacher_id = $2 AND is_active = TRUE
         FOR UPDATE`,
        [request.params.classroomId, user.sub],
      );

      if (classroom.rowCount === 0) {
        await client.query('ROLLBACK');
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }

      const student = await client.query(
        `SELECT id FROM users
         WHERE id = $1 AND role = 'student' AND is_active = TRUE`,
        [studentId],
      );

      if (student.rowCount === 0) {
        await client.query('ROLLBACK');
        return reply.code(404).send({ error: 'Active student account not found' });
      }

      const inserted = await client.query(
        `INSERT INTO classroom_members (classroom_id, student_id)
         VALUES ($1, $2)
         ON CONFLICT DO NOTHING
         RETURNING classroom_id`,
        [request.params.classroomId, studentId],
      );

      await client.query('COMMIT');

      if (inserted.rowCount === 0) {
        return reply.code(409).send({ error: 'Student is already in this classroom' });
      }

      return reply.code(201).send({ message: 'Student added successfully' });
    } catch (error) {
      await client.query('ROLLBACK').catch(() => undefined);
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not add student' });
    } finally {
      client.release();
    }
  });

  app.delete<{
    Params: { classroomId: string; studentId: string };
  }>('/classrooms/:classroomId/members/:studentId', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await requireDatabase(reply))) return;

    const user = getUser(request);
    if (!user.sub) {
      return reply.code(401).send({ error: 'Invalid session' });
    }
    if (user.role !== 'teacher' && user.role !== 'admin') {
      return reply.code(403).send({ error: 'Only teachers can remove members' });
    }

    try {
      const result = await getPool().query(
        `DELETE FROM classroom_members cm
         USING classrooms c
         WHERE cm.classroom_id = c.id
           AND cm.classroom_id = $1
           AND cm.student_id = $2
           AND c.teacher_id = $3
         RETURNING cm.student_id`,
        [request.params.classroomId, request.params.studentId, user.sub],
      );

      if (result.rowCount === 0) {
        return reply.code(404).send({
          error: 'Member not found or you do not own this classroom',
        });
      }

      return { message: 'Student removed successfully' };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not remove student' });
    }
  });
};

export default classroomRoutes;
