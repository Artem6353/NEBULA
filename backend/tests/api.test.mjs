import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { createLocalServer } from '../local/server.mjs';

let base;
let dir;
let server;
const token = 'test-moderation-token';

before(async () => {
  dir = mkdtempSync(join(tmpdir(), 'nebula-local-api-'));
  const created = createLocalServer({
    dbPath: join(dir, 'db.json'),
    adminToken: token,
    seed: false,
    allowedOrigins: 'http://localhost:3000',
  });
  server = created.server;
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  base = `http://127.0.0.1:${port}`;
});

after(async () => {
  await new Promise((resolve) => server.close(resolve));
  rmSync(dir, { recursive: true, force: true });
});

async function api(path, options = {}) {
  const headers = { ...(options.headers ?? {}) };
  if (options.body !== undefined) headers['content-type'] = 'application/json';
  return fetch(base + path, {
    method: options.method ?? 'GET',
    headers,
    body: options.body === undefined ? undefined : JSON.stringify(options.body),
  });
}

test('health reports an empty feed', async () => {
  const response = await api('/health');
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.status, 'ok');
  assert.equal(body.posts, 0);
});

test('post validation rejects short fields', async () => {
  const response = await api('/api/posts', {
    method: 'POST',
    body: { authorName: 'a', chapter: 'general', title: 'hi', body: 'short' },
  });
  assert.equal(response.status, 400);
  const body = await response.json();
  assert.equal(body.error.code, 'validation_failed');
});

test('non-object JSON bodies are rejected as 400, never 500', async () => {
  for (const path of ['/api/posts', '/api/feedback', '/api/newsletter']) {
    const response = await api(path, { method: 'POST', body: null });
    assert.equal(response.status, 400);
    assert.equal((await response.json()).error.code, 'invalid_json_object');
  }
  const arrayBody = await api('/api/posts', { method: 'POST', body: [] });
  assert.equal(arrayBody.status, 400);
  const health = await api('/health');
  assert.equal(health.status, 200);
});

test('new posts stay pending until moderation', async () => {
  const create = await api('/api/posts', {
    method: 'POST',
    body: {
      authorName: 'Тестер',
      chapter: 'chapter-1',
      title: 'Проверка очереди модерации',
      body: 'Этот текст достаточно длинный, чтобы пройти серверную проверку длины тела сообщения.',
    },
  });
  assert.equal(create.status, 201);
  const created = await create.json();
  assert.equal(created.status, 'pending');

  const publicFeed = await api('/api/posts');
  assert.equal(publicFeed.status, 200);
  assert.equal((await publicFeed.json()).items.length, 0);

  const noToken = await api('/api/admin/posts?status=pending');
  assert.equal(noToken.status, 401);

  const pending = await api('/api/admin/posts?status=pending', {
    headers: { authorization: `Bearer ${token}` },
  });
  assert.equal(pending.status, 200);
  assert.equal((await pending.json()).items.length, 1);

  const approve = await api(`/api/admin/posts/${created.id}`, {
    method: 'PATCH',
    headers: { authorization: `Bearer ${token}` },
    body: { status: 'approved' },
  });
  assert.equal(approve.status, 200);

  const feed = await (await api('/api/posts')).json();
  assert.equal(feed.items.length, 1);
  assert.equal(feed.items[0].title, 'Проверка очереди модерации');
  assert.equal(feed.items[0].status, undefined);

  const single = await api(`/api/posts/${created.id}`);
  assert.equal(single.status, 200);
  assert.equal((await single.json()).title, 'Проверка очереди модерации');

  const secondVote = await api(`/api/admin/posts/${created.id}`, {
    method: 'PATCH',
    headers: { authorization: `Bearer ${token}` },
    body: { status: 'rejected' },
  });
  assert.equal(secondVote.status, 409);
});

test('reports require a real post and are rate-limited per reporter', async () => {
  const feed = await (await api('/api/posts')).json();
  const postId = feed.items[0].id;
  const missing = await api('/api/reports', {
    method: 'POST',
    body: { postId: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', reason: 'spam' },
  });
  assert.equal(missing.status, 400);

  const first = await api('/api/reports', { method: 'POST', body: { postId, reason: 'spam', note: 'дубликат' } });
  assert.equal(first.status, 202);
  const duplicate = await api('/api/reports', { method: 'POST', body: { postId, reason: 'spam' } });
  assert.equal(duplicate.status, 409);
});

test('feedback validates rating and accepts a complete report', async () => {
  const bad = await api('/api/feedback', {
    method: 'POST',
    body: { build: '0.9.0-rc1', chapter: 'full', rating: 9, message: 'Слишком коротко', locale: 'ru' },
  });
  assert.equal(bad.status, 400);

  const good = await api('/api/feedback', {
    method: 'POST',
    body: {
      build: '0.9.0-rc1',
      chapter: 'full',
      rating: 4,
      message: 'Тихий и цельный опыт; хочется больше подсказок в третьей главе.',
      locale: 'ru',
    },
  });
  assert.equal(good.status, 202);
});

test('newsletter is idempotent and never enumerates addresses', async () => {
  const first = await api('/api/newsletter', {
    method: 'POST',
    body: { email: 'Reader@Example.com', locale: 'en', consent: true },
  });
  assert.equal(first.status, 202);
  const second = await api('/api/newsletter', {
    method: 'POST',
    body: { email: 'reader@example.com', locale: 'en', consent: true },
  });
  assert.equal(second.status, 202);

  const noConsent = await api('/api/newsletter', {
    method: 'POST',
    body: { email: 'reader@example.com', consent: false },
  });
  assert.equal(noConsent.status, 400);
});

test('CORS and method handling are explicit', async () => {
  const preflight = await api('/api/posts', {
    method: 'OPTIONS',
    headers: { origin: 'http://localhost:3000' },
  });
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get('access-control-allow-origin'), 'http://localhost:3000');

  const blocked = await api('/health', { headers: { origin: 'https://evil.example' } });
  assert.equal(blocked.status, 403);

  const wrongMethod = await api('/api/feedback');
  assert.equal(wrongMethod.status, 405);
  assert.match(wrongMethod.headers.get('allow') ?? '', /POST/);
});

test('oversized payloads are refused without crashing the process', async () => {
  const response = await api('/api/posts', {
    method: 'POST',
    body: { authorName: 'x'.repeat(20_000), chapter: 'general', title: 'Long', body: 'y'.repeat(100) },
  });
  assert.equal(response.status, 413);

  const health = await api('/health');
  assert.equal(health.status, 200);
});

test('a corrupted local database starts safely and is preserved', async () => {
  const corruptDir = mkdtempSync(join(tmpdir(), 'nebula-corrupt-api-'));
  const dbPath = join(corruptDir, 'db.json');
  writeFileSync(dbPath, '{ this is not json', 'utf8');
  const created = createLocalServer({ dbPath, seed: false, allowedOrigins: 'http://localhost:3000' });
  await new Promise((resolve) => created.server.listen(0, '127.0.0.1', resolve));
  const { port } = created.server.address();
  const response = await fetch(`http://127.0.0.1:${port}/health`);
  assert.equal(response.status, 200);
  assert.equal((await response.json()).posts, 0);
  assert.ok(readdirSync(corruptDir).some((name) => name.startsWith('db.json.corrupt-')));
  await new Promise((resolve) => created.server.close(resolve));
  rmSync(corruptDir, { recursive: true, force: true });
});

test('unknown routes are JSON 404', async () => {
  const response = await api('/api/nope');
  assert.equal(response.status, 404);
  assert.equal((await response.json()).error.code, 'not_found');
});