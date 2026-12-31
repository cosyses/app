import { Hono } from 'hono';

export const app = new Hono();

app.get('/', (c) => c.json({ node: process.versions.node }));
