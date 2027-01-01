import {
  AngularNodeAppEngine,
  createNodeRequestHandler,
  isMainModule,
  writeResponseToNodeResponse,
} from '@angular/ssr/node';
import express from 'express';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import type { PageData } from './app/page-data';
import { addNote, databaseName, latestNotes } from './notes';
import { isSameOrigin } from './same-origin';

const browserDistFolder = resolve(dirname(fileURLToPath(import.meta.url)), '../browser');

const app = express();
const angularApp = new AngularNodeAppEngine();

app.post('/notes', express.urlencoded({ extended: false }), (req, res, next) => {
  if (!isSameOrigin(req.get('origin'), req.get('host'))) {
    res.sendStatus(403);
    return;
  }
  addNote(req.body?.text)
    .then((added) => {
      if (added) {
        res.redirect(303, '/');
      } else {
        res.status(422).send('A note has 1 to 200 characters');
      }
    })
    .catch(next);
});

/**
 * Serve static files from /browser
 */
app.use(
  express.static(browserDistFolder, {
    maxAge: '1y',
    index: false,
    redirect: false,
  }),
);

/**
 * Handle all other requests by rendering the Angular application, which gets the data as REQUEST_CONTEXT.
 */
async function render(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  const page: PageData = { database: databaseName(), notes: await latestNotes() };
  const response = await angularApp.handle(req, page);
  if (response) {
    await writeResponseToNodeResponse(response, res);
  } else {
    next();
  }
}

app.use('/**', (req, res, next) => {
  render(req, res, next).catch(next);
});

/**
 * Start the server if this module is the main entry point.
 */
if (isMainModule(import.meta.url)) {
  const port = process.env['PORT'] || 4200;
  app.listen(port, () => {
    console.log(`Node Express server listening on http://localhost:${port}`);
  });
}

/**
 * Request handler used by the Angular CLI (for dev-server and during build).
 */
export const reqHandler = createNodeRequestHandler(app);
