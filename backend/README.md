# Classora API

Node.js 22, TypeScript, Fastify and PostgreSQL.

## API routes

- `GET /` — API information
- `GET /health` — process health
- `GET /ready` — database readiness

## Local setup

1. Install Node.js 22+ and PostgreSQL 16+.
2. Copy `.env.example` to `.env`.
3. Set a private `DATABASE_URL`.
4. Run `npm install`.
5. Run `npm run migrate`.
6. Run `npm run dev`.

## Database commands

- `npm run db:check`
- `npm run migrate`
- `npm run check`
- `npm run build`

Migrations are ordered SQL files in `migrations/` and tracked in
`schema_migrations`. Each migration runs in a transaction.

Never commit `.env`, database passwords, OTP codes or production secrets.

OTP delivery and verification endpoints, authentication tokens and
authorization policies are not implemented yet. The schema is groundwork,
not a production authentication system.

## Authentication API

- `POST /auth/request-otp` — request a development OTP.
- `POST /auth/verify-otp` — verify OTP, create/update the user and issue a JWT.
- `GET /auth/me` — return the authenticated user's profile (Bearer token required).

Request OTP JSON:
```json
{
  "phoneNumber": "03001234567",
  "role": "student",
  "displayName": "Student Name"
}
```

Verify OTP JSON:
```json
{
  "phoneNumber": "03001234567",
  "code": "123456",
  "role": "student",
  "displayName": "Student Name"
}
```

The development OTP is written to the backend server log and expires after five minutes.
OTP requests are limited to five per phone number in fifteen minutes, and verification
allows at most five attempts. Real SMS delivery is not configured; OTP requests are
intentionally disabled when `NODE_ENV=production` until an SMS provider is integrated.

Set strong, unique `JWT_SECRET` and `OTP_SECRET` values before deployment. Never use
the development defaults in production.


## Classroom API

All classroom endpoints require a valid JWT Bearer token.

- `POST /classrooms` — teacher creates a classroom.
- `POST /classrooms/join` — student joins using a join code.
- `GET /classrooms` — list classrooms available to the current user.
- `GET /classrooms/:classroomId` — classroom details for its teacher or members.
- `GET /classrooms/:classroomId/members` — list classroom students.
- `POST /classrooms/:classroomId/members` — teacher adds a student by student ID.
- `DELETE /classrooms/:classroomId/members/:studentId` — teacher removes a student.

Create classroom JSON:
```json
{ "name": "Quran Class", "description": "Hifz class" }
```

Join classroom JSON:
```json
{ "joinCode": "12CHARCODE12" }
```

Add student JSON:
```json
{ "studentId": "student-user-uuid" }
```

Run database migrations with `npm run migrate` after configuring DATABASE_URL.


## Lessons, Attendance and Assignments API

All endpoints require a JWT Bearer token.

- `POST /classrooms/:classroomId/lessons` — teacher creates a lesson.
- `GET /classrooms/:classroomId/lessons` — classroom members list lessons.
- `POST /classrooms/:classroomId/attendance` — teacher marks or updates attendance.
- `GET /classrooms/:classroomId/attendance` — teacher views class attendance; students view their own.
- `POST /classrooms/:classroomId/assignments` — teacher creates an assignment.
- `GET /classrooms/:classroomId/assignments` — classroom members list assignments.
- `POST /assignments/:assignmentId/submissions` — student submits or updates work.
- `GET /assignments/:assignmentId/submissions` — owning teacher views submissions.

Attendance status values: `present`, `absent`, `late`, `excused`.

Create lesson JSON:
```json
{ "title": "Lesson 1", "content": "Lesson notes", "resourceUrl": null }
```

Mark attendance JSON:
```json
{ "studentId": "student-user-uuid", "date": "2026-12-13", "status": "present" }
```

Create assignment JSON:
```json
{ "title": "Homework 1", "instructions": "Complete the exercise", "dueAt": "2026-12-20T18:00:00Z" }
```

Submit assignment JSON:
```json
{ "content": "My completed work", "attachmentUrl": null }
```

Apply the database migration with `npm run migrate` after configuring DATABASE_URL.


## Chat and Messaging API

All endpoints require a JWT Bearer token.

- `POST /conversations/direct` — create or retrieve a direct conversation. JSON: `{ "userId": "..." }`.
- `POST /conversations/group` — teacher creates a group for a classroom. JSON: `{ "classroomId": "...", "title": "Class Group" }`.
- `GET /conversations` — list current user's conversations and unread counts.
- `GET /conversations/:conversationId/messages?limit=30` — list messages; optional `before` timestamp for older messages.
- `POST /conversations/:conversationId/messages` — send a message. JSON: `{ "body": "Hello", "messageType": "text" }`.
- `PATCH /conversations/:conversationId/messages/:messageId` — edit your own text message. JSON: `{ "body": "Updated text" }`.
- `DELETE /conversations/:conversationId/messages/:messageId` — soft-delete your own message.
- `POST /conversations/:conversationId/read` — mark conversation as read.

Message types: `text`, `image`, `file`. Image/file URLs are references only; file upload/storage is not implemented yet. These REST endpoints do not provide real-time delivery; WebSocket support is a later phase.

Run `npm run migrate` after configuring DATABASE_URL to apply migration 004.


## Real-Time Messaging (WebSocket)

Connect to `ws(s)://YOUR_API_HOST/realtime` with an HTTP Authorization header:

`Authorization: Bearer YOUR_JWT_TOKEN`

The authenticated user must be a member of a conversation before sending or receiving its events.

Client events:

- `{"type":"ping"}` — connection heartbeat.
- `{"type":"message","conversationId":"UUID","body":"Hello","messageType":"text"}` — send and persist a message.
- `{"type":"typing","conversationId":"UUID"}` — notify other members that typing started.
- `{"type":"stop_typing","conversationId":"UUID"}` — notify other members that typing stopped.
- `{"type":"read","conversationId":"UUID"}` — update the current member's read timestamp.

Server events include `connected`, `pong`, `message`, `message_sent`,
`delivery`, `typing`, `read`, `presence`, and `error`.

Delivery notifications mean at least one other conversation member had an active
connection when the message was broadcast. This is not a persistent per-device
delivery receipt. Presence is in-memory and applies to this server instance.
For multi-instance deployments, use a shared pub/sub service such as Redis.
Clients should reconnect with exponential backoff and reload messages using
the REST message history endpoint after reconnecting.

This stage does not implement push notifications, media upload, or end-to-end encryption.


## Notifications API

All routes require a JWT Bearer token.

- `GET /notifications?limit=30` — list notifications and unread count.
- `GET /notifications/unread-count` — get unread count.
- `PATCH /notifications/:notificationId/read` — mark one as read.
- `POST /notifications/read-all` — mark all as read.
- `DELETE /notifications/:notificationId` — delete one notification.
- `POST /notifications/devices` — register a device push token.
- `DELETE /notifications/devices` — unregister a device token.

Register device JSON:
```json
{ "platform": "android", "pushToken": "FCM_DEVICE_TOKEN" }
```

Delete device JSON:
```json
{ "pushToken": "FCM_DEVICE_TOKEN" }
```

The internal notification service is available from
`src/notifications/service.ts` through `createNotification()` and
`createNotifications()`.

This stage stores notifications and device tokens. It does not yet send
Firebase Cloud Messaging push notifications. Firebase project credentials
and the FCM sending service must be configured in a later stage.

Apply database migration 005 with `npm run migrate` after configuring DATABASE_URL.
