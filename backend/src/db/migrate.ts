import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { closePool, getPool, isDatabaseConfigured } from './pool';

const main = async (): Promise<void> => {
  if (!isDatabaseConfigured()) {
    throw new Error('DATABASE_URL is missing. Configure PostgreSQL before running migrations.');
  }

  const pool = getPool();
  const directory = path.resolve(__dirname, '../../migrations');

  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        id BIGSERIAL PRIMARY KEY,
        filename TEXT NOT NULL UNIQUE,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      )
    `);

    const files = (await readdir(directory))
      .filter((file) => file.endsWith('.sql'))
      .sort();

    for (const filename of files) {
      const existing = await pool.query(
        'SELECT 1 FROM schema_migrations WHERE filename = $1',
        [filename],
      );

      if (existing.rowCount) {
        process.stdout.write(`Already applied: ${filename}\n`);
        continue;
      }

      const sql = await readFile(path.join(directory, filename), 'utf8');
      const client = await pool.connect();

      try {
        await client.query('BEGIN');
        await client.query(sql);
        await client.query(
          'INSERT INTO schema_migrations (filename) VALUES ($1)',
          [filename],
        );
        await client.query('COMMIT');
        process.stdout.write(`Applied: ${filename}\n`);
      } catch (error) {
        await client.query('ROLLBACK');
        throw error;
      } finally {
        client.release();
      }
    }

    process.stdout.write('Database migrations completed.\n');
  } finally {
    await closePool();
  }
};

main().catch((error: unknown) => {
  process.stderr.write(`${String(error)}\n`);
  process.exitCode = 1;
});