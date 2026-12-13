import Fastify from 'fastify';

const app = Fastify({
  logger: true,
});

app.get('/', async () => ({
  name: 'Classora API',
  message: 'Welcome to Classora',
  status: 'running',
}));

app.get('/health', async () => ({
  status: 'ok',
  service: 'classora-api',
  timestamp: new Date().toISOString(),
}));

const start = async (): Promise<void> => {
  try {
    const port = Number(process.env.PORT ?? 3000);
    await app.listen({ host: '0.0.0.0', port });
  } catch (error) {
    app.log.error(error);
    process.exit(1);
  }
};

void start();