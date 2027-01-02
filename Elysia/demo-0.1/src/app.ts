import { readFileSync } from 'node:fs';
import { Elysia } from 'elysia';
import { addNote, databaseName, latestNotes } from './notes.ts';
import { renderPage } from './page.ts';
import { isSameOrigin } from './same-origin.ts';

const { version } = JSON.parse(
  readFileSync(new URL('../node_modules/elysia/package.json', import.meta.url), 'utf8'),
) as { version: string };

export const app = new Elysia()
  .get('/', async ({ set }) => {
    set.headers['Content-Type'] = 'text/html; charset=utf-8';
    return renderPage({ framework: 'Elysia', version, database: databaseName(), notes: await latestNotes() });
  })
  .post('/notes', async ({ request }): Promise<Response> => {
    if (!isSameOrigin(request.headers.get('origin') ?? undefined, request.headers.get('host') ?? undefined)) {
      return new Response('Forbidden', { status: 403 });
    }
    // Elysia 0.1 only reads JSON and text itself
    const form = await request.formData();
    if (!(await addNote(form.get('text')))) {
      return new Response('A note has 1 to 200 characters', { status: 422 });
    }
    return new Response(null, { status: 303, headers: { Location: '/' } });
  })
  .get('/api/notes', () => latestNotes());
