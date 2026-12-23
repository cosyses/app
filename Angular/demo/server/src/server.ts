import {
  AngularNodeAppEngine,
  createNodeRequestHandler,
  isMainModule,
  writeResponseToNodeResponse,
} from '@angular/ssr/node';
import express from 'express';
import { join } from 'node:path';
import type { PageData } from './app/page-data';
import { addNote, databaseName, latestNotes } from './notes';
import { isSameOrigin } from './same-origin';

const browserDistFolder = join(import.meta.dirname, '../browser');

const app = express();
const angularApp = new AngularNodeAppEngine();

app.post('/notes', express.urlencoded(), async (req, res) => {
  if (!isSameOrigin(req.get('origin'), req.get('host'))) {
    res.sendStatus(403);
  } else if (!(await addNote(req.body?.text))) {
    res.status(422).send('A note has 1 to 200 characters');
  } else {
    res.redirect(303, '/');
  }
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
app.use(async (req, res, next) => {
  const page: PageData = { database: databaseName(), notes: await latestNotes() };
  const response = await angularApp.handle(req, page);
  if (response) {
    await writeResponseToNodeResponse(response, res);
  } else {
    next();
  }
});

/**
 * Start the server if this module is the main entry point.
 */
if (isMainModule(import.meta.url)) {
  const port = process.env['PORT'] || 4200;
  app.listen(port, (error) => {
    if (error) {
      throw error;
    }

    console.log(`Node Express server listening on http://localhost:${port}`);
  });
}

/**
 * Request handler used by the Angular CLI (for dev-server and during build).
 */
export const reqHandler = createNodeRequestHandler(app);
