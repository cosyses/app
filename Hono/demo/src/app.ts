import { readFileSync } from 'node:fs';
import { Hono } from 'hono';
import { csrf } from 'hono/csrf';
import { addNote, databaseName, latestNotes } from './notes.ts';
import { renderPage } from './page.ts';

// Hono does not export its version
const { version } = JSON.parse(
  readFileSync(new URL('../node_modules/hono/package.json', import.meta.url), 'utf8'),
) as { version: string };

export const app = new Hono();

// Refuses forms that were sent by another site
app.use(csrf());

app.get('/', async (c) =>
  c.html(renderPage({ framework: 'Hono', version, database: databaseName(), notes: await latestNotes() })),
);

app.post('/notes', async (c) => {
  const { text } = await c.req.parseBody();
  if (!(await addNote(text))) {
    return c.text('A note has 1 to 200 characters', 422);
  }
  return c.redirect('/', 303);
});

app.get('/api/notes', async (c) => c.json(await latestNotes()));
