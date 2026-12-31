import assert from 'node:assert/strict';
import { after, test } from 'node:test';

// A database of its own, not that of .env
delete process.env.DATABASE_URL;
process.env.SQLITE_PATH = ':memory:';
process.env.NODE_ENV = 'test';
const { app } = await import('../src/app.ts');

after(() => app.close());

function post(text: string, headers = {}) {
  return app.inject({
    method: 'POST',
    url: '/notes',
    headers: { 'content-type': 'application/x-www-form-urlencoded', ...headers },
    payload: new URLSearchParams({ text }).toString(),
  });
}

test('adds a note', async () => {
  assert.equal((await post('First <note>')).statusCode, 303);
  assert.match((await app.inject('/')).body, /First &lt;note&gt;/);
});

test('refuses an empty note', async () => {
  assert.equal((await post(' ')).statusCode, 422);
});

test('refuses other sites', async () => {
  assert.equal((await post('Note', { origin: 'http://evil.example' })).statusCode, 403);
});
