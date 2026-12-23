import express from 'express';

export const app = express();

app.disable('x-powered-by');

app.get('/', (request, response) => {
  response.json({ node: process.versions.node });
});
