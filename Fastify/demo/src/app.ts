import formbody from '@fastify/formbody';
import { fastify } from 'fastify';
import { addNote, databaseName, latestNotes } from './notes.ts';
import { renderPage } from './page.ts';
import { isSameOrigin } from './same-origin.ts';

export const app = fastify({ logger: process.env.NODE_ENV !== 'test' });

app.register(formbody);

app.get('/', async (request, reply) => {
  reply.type('text/html; charset=utf-8');
  return renderPage({ framework: 'Fastify', version: app.version, database: databaseName(), notes: await latestNotes() });
});

app.post<{ Body: { text?: string } | undefined }>('/notes', async (request, reply) => {
  if (!isSameOrigin(request.headers.origin, request.headers.host)) {
    return reply.code(403).send('Forbidden');
  }
  if (!(await addNote(request.body?.text))) {
    return reply.code(422).send('A note has 1 to 200 characters');
  }
  return reply.redirect('/', 303);
});

app.get('/api/notes', async () => latestNotes());
