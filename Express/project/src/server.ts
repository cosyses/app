import { app } from './app.ts';

const port = Number(process.env.PORT ?? 3000);

app.listen(port, (error?: Error) => {
  if (error) {
    throw error;
  }
  console.log(`Listening on port ${port}`);
});
