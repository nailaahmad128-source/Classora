# Classora API

Initial backend foundation using Node.js, TypeScript and Fastify.

## Routes

- `GET /` — API welcome response
- `GET /health` — service health check

## Run locally

1. Install Node.js 22 or newer.
2. Run `npm install`.
3. Run `npm run dev`.
4. Open `http://localhost:3000/health`.

## Build

- `npm run check`
- `npm run build`
- `npm start`

Database, authentication, OTP and messaging will be added in later phases.
Never commit `.env` files or production secrets.