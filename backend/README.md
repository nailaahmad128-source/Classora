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