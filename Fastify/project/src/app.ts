import { fastify } from 'fastify';

export const app = fastify({ logger: true });

app.get('/', async () => ({ node: process.versions.node }));
