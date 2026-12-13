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
