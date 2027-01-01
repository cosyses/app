import { readFileSync } from 'node:fs';
import { Elysia, t } from 'elysia';
import { addNote, databaseName, latestNotes } from './notes.ts';
import { renderPage } from './page.ts';
import { isSameOrigin } from './same-origin.ts';

const { version } = JSON.parse(
  readFileSync(new URL('../node_modules/elysia/package.json', import.meta.url), 'utf8'),
) as { version: string };

export const app = new Elysia()
  .get('/', async ({ set }) => {
    set.headers['content-type'] = 'text/html; charset=utf-8';
    return renderPage({ framework: 'Elysia', version, database: databaseName(), notes: await latestNotes() });
  })
  .post(
    '/notes',
    async ({ body, headers, redirect, set }) => {
      if (!isSameOrigin(headers.origin, headers.host)) {
        set.status = 403;
        return 'Forbidden';
      }
      if (!(await addNote(body.text))) {
        set.status = 422;
        return 'A note has 1 to 200 characters';
      }
      return redirect('/', 303);
    },
    { body: t.Object({ text: t.String() }) },
  )
  .get('/api/notes', () => latestNotes());
