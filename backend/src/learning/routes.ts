import type {
  FastifyPluginAsync,
  FastifyRequest,
  FastifyReply,
} from 'fastify';
import { getPool, isDatabaseConfigured } from '../db/pool';

type AuthUser = {
  sub?: string;
  role?: string;
};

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

const isTeacher = (user: AuthUser): boolean =>
  user.role === 'teacher' || user.role === 'admin';

const hasClassAccess = async (
  classroomId: string,
  userId: string,
): Promise<boolean> => {
  const result = await getPool().query(
    `SELECT 1 FROM classrooms c
     WHERE c.id = $1 AND (
       c.teacher_id = $2 OR EXISTS (
         SELECT 1 FROM classroom_members cm
         WHERE cm.classroom_id = c.id AND cm.student_id = $2
       )
     )`,
    [classroomId, userId],
  );
  return (result.rowCount ?? 0) > 0;
};

const ownsClass = async (
  classroomId: string,
  userId: string,
): Promise<boolean> => {
  const result = await getPool().query(
    `SELECT 1 FROM classrooms
     WHERE id = $1 AND teacher_id = $2 AND is_active = TRUE`,
    [classroomId, userId],
  );
  return (result.rowCount ?? 0) > 0;
};

const learningRoutes: FastifyPluginAsync = async (app) => {
  // Teacher creates a lesson.
  app.post<{
    Params: { classroomId: string };
    Body: {
      title?: string;
      content?: string;
      resourceUrl?: string;
      scheduledAt?: string;
    };
  }>('/classrooms/:classroomId/lessons', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (!isTeacher(user)) return reply.code(403).send({ error: 'Only teachers can create lessons' });

    const { title, content, resourceUrl, scheduledAt } = request.body ?? {};
    const cleanTitle = title?.trim();
    if (!cleanTitle || cleanTitle.length > 160) {
      return reply.code(400).send({ error: 'Lesson title is required (maximum 160 characters)' });
    }
    if (content && content.length > 20000) {
      return reply.code(400).send({ error: 'Lesson content is too long' });
    }
    if (resourceUrl && resourceUrl.length > 2048) {
      return reply.code(400).send({ error: 'Resource URL is too long' });
    }
    if (scheduledAt && Number.isNaN(Date.parse(scheduledAt))) {
      return reply.code(400).send({ error: 'Invalid scheduledAt date' });
    }

    try {
      if (!(await ownsClass(request.params.classroomId, user.sub))) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }
      const result = await getPool().query(
        `INSERT INTO lessons
         (classroom_id, teacher_id, title, content, resource_url, scheduled_at)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING *`,
        [request.params.classroomId, user.sub, cleanTitle, content ?? null, resourceUrl ?? null, scheduledAt ?? null],
      );
      return reply.code(201).send({ message: 'Lesson created', lesson: result.rows[0] });
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not create lesson' });
    }
  });

  // Classroom members list lessons.
  app.get<{
    Params: { classroomId: string };
  }>('/classrooms/:classroomId/lessons', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      if (!(await hasClassAccess(request.params.classroomId, user.sub))) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }
      const result = await getPool().query(
        `SELECT id, classroom_id, teacher_id, title, content,
                resource_url, scheduled_at, created_at, updated_at
         FROM lessons
         WHERE classroom_id = $1
         ORDER BY created_at DESC`,
        [request.params.classroomId],
      );
      return { lessons: result.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load lessons' });
    }
  });

  // Teacher marks or updates a student's attendance.
  app.post<{
    Params: { classroomId: string };
    Body: {
      studentId?: string;
      date?: string;
      status?: string;
      notes?: string;
    };
  }>('/classrooms/:classroomId/attendance', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (!isTeacher(user)) return reply.code(403).send({ error: 'Only teachers can mark attendance' });

    const { studentId, date, status, notes } = request.body ?? {};
    const attendanceDate = date ?? new Date().toISOString().slice(0, 10);
    if (!studentId) return reply.code(400).send({ error: 'studentId is required' });
    if (!['present', 'absent', 'late', 'excused'].includes(status ?? '')) {
      return reply.code(400).send({ error: 'Status must be present, absent, late or excused' });
    }
    if (!/^\d{4}-\d{2}-\d{2}$/.test(attendanceDate) ||
        Number.isNaN(Date.parse(`${attendanceDate}T00:00:00Z`))) {
      return reply.code(400).send({ error: 'Date must use YYYY-MM-DD format' });
    }
    if (notes && notes.length > 500) {
      return reply.code(400).send({ error: 'Notes must be 500 characters or fewer' });
    }

    try {
      if (!(await ownsClass(request.params.classroomId, user.sub))) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }
      const member = await getPool().query(
        `SELECT 1 FROM classroom_members
         WHERE classroom_id = $1 AND student_id = $2`,
        [request.params.classroomId, studentId],
      );
      if ((member.rowCount ?? 0) === 0) {
        return reply.code(404).send({ error: 'Student is not a member of this classroom' });
      }

      const result = await getPool().query(
        `INSERT INTO attendance
         (classroom_id, student_id, marked_by, attendance_date, status, notes)
         VALUES ($1, $2, $3, $4, $5, $6)
         ON CONFLICT (classroom_id, student_id, attendance_date)
         DO UPDATE SET status = EXCLUDED.status,
                       notes = EXCLUDED.notes,
                       marked_by = EXCLUDED.marked_by,
                       updated_at = NOW()
         RETURNING *`,
        [request.params.classroomId, studentId, user.sub, attendanceDate, status, notes ?? null],
      );
      return { message: 'Attendance saved', attendance: result.rows[0] };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not save attendance' });
    }
  });

  // Teacher sees all attendance; students see only their own.
  app.get<{
    Params: { classroomId: string };
    Querystring: { date?: string; studentId?: string };
  }>('/classrooms/:classroomId/attendance', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    const { date, studentId } = request.query ?? {};
    if (date && !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      return reply.code(400).send({ error: 'Date must use YYYY-MM-DD format' });
    }

    try {
      if (!(await hasClassAccess(request.params.classroomId, user.sub))) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }
      const teacher = await ownsClass(request.params.classroomId, user.sub);
      const targetStudent = teacher ? (studentId ?? null) : user.sub;

      const result = await getPool().query(
        `SELECT a.id, a.classroom_id, a.student_id,
                p.display_name, a.attendance_date, a.status,
                a.notes, a.marked_by, a.created_at, a.updated_at
         FROM attendance a
         LEFT JOIN profiles p ON p.user_id = a.student_id
         WHERE a.classroom_id = $1
           AND ($2::date IS NULL OR a.attendance_date = $2::date)
           AND ($3::uuid IS NULL OR a.student_id = $3::uuid)
         ORDER BY a.attendance_date DESC, p.display_name ASC`,
        [request.params.classroomId, date ?? null, targetStudent],
      );
      return { attendance: result.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load attendance' });
    }
  });

  // Teacher creates an assignment.
  app.post<{
    Params: { classroomId: string };
    Body: { title?: string; instructions?: string; dueAt?: string };
  }>('/classrooms/:classroomId/assignments', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (!isTeacher(user)) return reply.code(403).send({ error: 'Only teachers can create assignments' });

    const { title, instructions, dueAt } = request.body ?? {};
    const cleanTitle = title?.trim();
    if (!cleanTitle || cleanTitle.length > 160) {
      return reply.code(400).send({ error: 'Assignment title is required (maximum 160 characters)' });
    }
    if (instructions && instructions.length > 20000) {
      return reply.code(400).send({ error: 'Instructions are too long' });
    }
    if (dueAt && Number.isNaN(Date.parse(dueAt))) {
      return reply.code(400).send({ error: 'Invalid dueAt date' });
    }

    try {
      if (!(await ownsClass(request.params.classroomId, user.sub))) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }
      const result = await getPool().query(
        `INSERT INTO assignments
         (classroom_id, teacher_id, title, instructions, due_at)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING *`,
        [request.params.classroomId, user.sub, cleanTitle, instructions ?? null, dueAt ?? null],
      );
      return reply.code(201).send({ message: 'Assignment created', assignment: result.rows[0] });
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not create assignment' });
    }
  });

  // Classroom members list assignments and their own submission state.
  app.get<{
    Params: { classroomId: string };
  }>('/classrooms/:classroomId/assignments', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });

    try {
      if (!(await hasClassAccess(request.params.classroomId, user.sub))) {
        return reply.code(404).send({ error: 'Classroom not found or access denied' });
      }
      const result = await getPool().query(
        `SELECT a.id, a.classroom_id, a.teacher_id, a.title,
                a.instructions, a.due_at, a.created_at,
                s.id AS submission_id, s.submitted_at,
                CASE WHEN s.id IS NULL THEN FALSE ELSE TRUE END AS submitted
         FROM assignments a
         LEFT JOIN assignment_submissions s
           ON s.assignment_id = a.id AND s.student_id = $2
         WHERE a.classroom_id = $1
         ORDER BY a.created_at DESC`,
        [request.params.classroomId, user.sub],
      );
      return { assignments: result.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load assignments' });
    }
  });

  // Student submits or updates their assignment.
  app.post<{
    Params: { assignmentId: string };
    Body: { content?: string; attachmentUrl?: string };
  }>('/assignments/:assignmentId/submissions', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (user.role !== 'student') {
      return reply.code(403).send({ error: 'Only students can submit assignments' });
    }

    const content = request.body?.content?.trim();
    const attachmentUrl = request.body?.attachmentUrl?.trim();
    if (!content && !attachmentUrl) {
      return reply.code(400).send({ error: 'Submission content or attachmentUrl is required' });
    }
    if (content && content.length > 20000) {
      return reply.code(400).send({ error: 'Submission content is too long' });
    }
    if (attachmentUrl && attachmentUrl.length > 2048) {
      return reply.code(400).send({ error: 'Attachment URL is too long' });
    }

    try {
      const assignment = await getPool().query(
        `SELECT a.id, a.classroom_id, a.due_at
         FROM assignments a
         JOIN classroom_members cm ON cm.classroom_id = a.classroom_id
         WHERE a.id = $1 AND cm.student_id = $2`,
        [request.params.assignmentId, user.sub],
      );
      if (assignment.rowCount === 0) {
        return reply.code(404).send({ error: 'Assignment not found or access denied' });
      }

      const result = await getPool().query(
        `INSERT INTO assignment_submissions
         (assignment_id, student_id, content, attachment_url)
         VALUES ($1, $2, $3, $4)
         ON CONFLICT (assignment_id, student_id)
         DO UPDATE SET content = EXCLUDED.content,
                       attachment_url = EXCLUDED.attachment_url,
                       submitted_at = NOW(),
                       updated_at = NOW()
         RETURNING *`,
        [request.params.assignmentId, user.sub, content ?? null, attachmentUrl ?? null],
      );
      return reply.code(201).send({ message: 'Assignment submitted', submission: result.rows[0] });
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not submit assignment' });
    }
  });

  // Only the classroom teacher can inspect submissions.
  app.get<{
    Params: { assignmentId: string };
  }>('/assignments/:assignmentId/submissions', {
    preHandler: authenticate,
  }, async (request, reply) => {
    if (!(await databaseReady(reply))) return;
    const user = currentUser(request);
    if (!user.sub) return reply.code(401).send({ error: 'Invalid session' });
    if (!isTeacher(user)) return reply.code(403).send({ error: 'Only teachers can view all submissions' });

    try {
      const result = await getPool().query(
        `SELECT s.id, s.assignment_id, s.student_id,
                p.display_name, s.content, s.attachment_url,
                s.submitted_at, s.updated_at
         FROM assignment_submissions s
         JOIN assignments a ON a.id = s.assignment_id
         LEFT JOIN profiles p ON p.user_id = s.student_id
         WHERE s.assignment_id = $1 AND a.teacher_id = $2
         ORDER BY s.submitted_at DESC`,
        [request.params.assignmentId, user.sub],
      );
      return { submissions: result.rows };
    } catch (error) {
      request.log.error(error);
      return reply.code(500).send({ error: 'Could not load submissions' });
    }
  });
};

export default learningRoutes;
