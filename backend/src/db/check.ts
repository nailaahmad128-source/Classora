import { closePool, getPool, isDatabaseConfigured } from './pool';

const main = async (): Promise<void> => {
  if (!isDatabaseConfigured()) {
    throw new Error('DATABASE_URL is missing. Configure it before checking PostgreSQL.');
  }

  try {
    const result = await getPool().query(
      'SELECT current_database() AS database, NOW() AS server_time',
    );

    process.stdout.write(
      `Database connected: ${result.rows[0].database}\n`,
    );
  } finally {
    await closePool();
  }
};

main().catch((error: unknown) => {
  process.stderr.write(`${String(error)}\n`);
  process.exitCode = 1;
});