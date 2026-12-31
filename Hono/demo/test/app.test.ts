import assert from 'node:assert/strict';
import { test } from 'node:test';

// A database of its own, not that of .env
delete process.env.DATABASE_URL;
process.env.SQLITE_PATH = ':memory:';
const { app } = await import('../src/app.ts');

function post(text: string, origin = 'http://localhost') {
  return app.request('/notes', { method: 'POST', body: new URLSearchParams({ text }), headers: { Origin: origin } });
}

test('adds a note', async () => {
  assert.equal((await post('First <note>')).status, 303);
  assert.match(await (await app.request('/')).text(), /First &lt;note&gt;/);
});

test('refuses an empty note', async () => {
  assert.equal((await post(' ')).status, 422);
});

test('refuses other sites', async () => {
  assert.equal((await post('Note', 'http://evil.example')).status, 403);
});
