import { createRequire } from 'node:module';
import { bodyParser } from '@koa/bodyparser';
import Router from '@koa/router';
import Koa from 'koa';
import { addNote, databaseName, latestNotes } from './notes.ts';
import { renderPage } from './page.ts';
import { isSameOrigin } from './same-origin.ts';

const { version } = createRequire(import.meta.url)('koa/package.json') as { version: string };

export const app = new Koa();

const router = new Router();

router.get('/', async (context) => {
  context.type = 'html';
  context.body = renderPage({ framework: 'Koa', version, database: databaseName(), notes: await latestNotes() });
});

router.post('/notes', async (context) => {
  const form = context.request.body as { text?: string } | undefined;
  if (!isSameOrigin(context.get('Origin') || undefined, context.get('Host'))) {
    context.status = 403;
  } else if (!(await addNote(form?.text))) {
    context.status = 422;
    context.body = 'A note has 1 to 200 characters';
  } else {
    context.status = 303;
    context.redirect('/');
  }
});

router.get('/api/notes', async (context) => {
  context.body = await latestNotes();
});

app.use(bodyParser({ enableTypes: ['form'] }));
app.use(router.routes());
app.use(router.allowedMethods());
