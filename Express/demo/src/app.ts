import { createRequire } from 'node:module';
import express from 'express';
import { addNote, databaseName, latestNotes } from './notes.ts';
import { renderPage } from './page.ts';
import { isSameOrigin } from './same-origin.ts';

const { version } = createRequire(import.meta.url)('express/package.json') as { version: string };

export const app = express();

app.disable('x-powered-by');
app.use(express.urlencoded());

app.get('/', async (request, response) => {
  response.send(renderPage({ framework: 'Express', version, database: databaseName(), notes: await latestNotes() }));
});

app.post('/notes', async (request, response) => {
  if (!isSameOrigin(request.get('origin'), request.get('host'))) {
    response.sendStatus(403);
  } else if (!(await addNote(request.body?.text))) {
    response.status(422).send('A note has 1 to 200 characters');
  } else {
    response.redirect(303, '/');
  }
});

app.get('/api/notes', async (request, response) => {
  response.json(await latestNotes());
});
