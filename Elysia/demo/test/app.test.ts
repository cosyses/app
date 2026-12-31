import { expect, test } from 'bun:test';

// A database of its own, not that of .env
delete process.env.DATABASE_URL;
process.env.SQLITE_PATH = ':memory:';
const { app } = await import('../src/app.ts');

const url = 'http://localhost';

function post(text: string, headers = {}) {
  return app.handle(
    new Request(`${url}/notes`, {
      method: 'POST',
      body: new URLSearchParams({ text }),
      headers: { Host: 'localhost', ...headers },
    }),
  );
}

test('adds a note', async () => {
  expect((await post('First <note>')).status).toBe(303);
  expect(await (await app.handle(new Request(url))).text()).toContain('First &lt;note&gt;');
});

test('refuses an empty note', async () => {
  expect((await post(' ')).status).toBe(422);
});

test('refuses other sites', async () => {
  expect((await post('Note', { Origin: 'http://evil.example' })).status).toBe(403);
});
