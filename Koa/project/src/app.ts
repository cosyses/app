import Router from '@koa/router';
import Koa from 'koa';

export const app = new Koa();

const router = new Router();

router.get('/', (context) => {
  context.body = { node: process.versions.node };
});

app.use(router.routes());
app.use(router.allowedMethods());
