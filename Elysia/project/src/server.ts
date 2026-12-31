import { app } from './app.ts';

app.listen(Number(process.env.PORT ?? 3000), ({ port }) => {
  console.log(`Listening on port ${port}`);
});
