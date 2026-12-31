import assert from 'node:assert/strict';
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { after, before, test } from 'node:test';

// A database of its own, not that of .env
delete process.env.DATABASE_URL;
process.env.SQLITE_PATH = ':memory:';
const { app } = await import('../src/app.ts');

let server: Server;
let url: string;

before(async () => {
  await new Promise<void>((resolve) => {
    server = app.listen(0, '127.0.0.1', () => resolve());
  });
  url = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
});

after(() => {
  server.close();
});

function post(text: string, headers = {}) {
  return fetch(`${url}/notes`, { method: 'POST', body: new URLSearchParams({ text }), headers, redirect: 'manual' });
}

test('adds a note', async () => {
  assert.equal((await post('First <note>')).status, 303);
  assert.match(await (await fetch(url)).text(), /First &lt;note&gt;/);
});

test('refuses an empty note', async () => {
  assert.equal((await post(' ')).status, 422);
});

test('refuses other sites', async () => {
  assert.equal((await post('Note', { Origin: 'http://evil.example' })).status, 403);
});
