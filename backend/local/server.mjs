// NEBULA local backend adapter.
// A dependency-free, file-backed implementation of the public API contract
// for local development and end-to-end checks. It deliberately does NOT
// implement authentication or production moderation: the Supabase schema in
// ../migrations is the production source of truth.

import { createServer } from 'node:http';
import { readFileSync, writeFileSync, renameSync, existsSync, mkdirSync, copyFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { randomUUID, timingSafeEqual, createHash } from 'node:crypto';

const HERE = dirname(fileURLToPath(import.meta.url));
const MAX_BODY = 16 * 1024;
const POST_CHAPTERS = new Set(['chapter-1', 'chapter-2', 'chapter-3', 'general']);
const REPORT_REASONS = new Set(['spoiler', 'abuse', 'spam', 'other']);
const RATE_WINDOW_MS = 60_000;
const RATE_LIMIT = 30;

function nowIso() {
  return new Date().toISOString();
}

function emptyState() {
  return { posts: [], reports: [], feedback: [], newsletter: [] };
}

function readStateFile(filePath, label) {
  try {
    return JSON.parse(readFileSync(filePath, 'utf8'));
  } catch (error) {
    // Never let a damaged local database prevent startup. Preserve the file
    // before the first successful write can replace it.
    console.error(`local-api: cannot parse ${label} ${filePath}: ${error.message}`);
    try {
      copyFileSync(filePath, `${filePath}.corrupt-${Date.now()}`);
    } catch (copyError) {
      console.error(`local-api: could not preserve damaged ${label}: ${copyError.message}`);
    }
    return null;
  }
}

function loadState(dbPath, useSeed) {
  if (existsSync(dbPath)) {
    const parsed = readStateFile(dbPath, 'database');
    if (parsed === null) return emptyState();
    return {
      posts: Array.isArray(parsed.posts) ? parsed.posts : [],
      reports: Array.isArray(parsed.reports) ? parsed.reports : [],
      feedback: Array.isArray(parsed.feedback) ? parsed.feedback : [],
      newsletter: Array.isArray(parsed.newsletter) ? parsed.newsletter : [],
    };
  }
  if (useSeed) {
    const seedPath = join(HERE, 'seed.json');
    if (existsSync(seedPath)) {
      const parsed = readStateFile(seedPath, 'seed');
      if (parsed === null) return emptyState();
      return {
        posts: Array.isArray(parsed.posts) ? parsed.posts : [],
        reports: [],
        feedback: [],
        newsletter: [],
      };
    }
  }
  return emptyState();
}

function clean(value, { min = 1, max = 4000 } = {}) {
  if (typeof value !== 'string') return null;
  const out = value.replace(/\r\n/g, '\n').trim();
  if (out.length < min || out.length > max) return null;
  return out;
}

function emailValid(value) {
  if (typeof value !== 'string') return false;
  const email = value.trim().toLowerCase();
  return email.length <= 254 && /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email);
}

function send(res, status, payload, extraHeaders = {}) {
  const body = payload === null ? '' : JSON.stringify(payload);
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'content-length': Buffer.byteLength(body),
    'cache-control': 'no-store',
    'x-content-type-options': 'nosniff',
    'referrer-policy': 'no-referrer',
    ...extraHeaders,
  });
  res.end(body);
}

function fail(res, status, code, message, extra = {}) {
  send(res, status, { error: { code, message, ...extra } });
}

function tokenMatches(expected, actual) {
  if (!expected || !actual) return false;
  const a = createHash('sha256').update(expected).digest();
  const b = createHash('sha256').update(actual).digest();
  return timingSafeEqual(a, b);
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];
    let settled = false;
    const settle = (fn, value) => {
      if (settled) return;
      settled = true;
      fn(value);
    };
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY) {
        req.resume();
        settle(reject, Object.assign(new Error('payload too large'), { status: 413, code: 'payload_too_large' }));
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (size > MAX_BODY) return;
      if (size === 0) return settle(reject, Object.assign(new Error('empty body'), { status: 400, code: 'empty_body' }));
      try {
        settle(resolve, JSON.parse(Buffer.concat(chunks).toString('utf8')));
      } catch {
        settle(reject, Object.assign(new Error('invalid JSON'), { status: 400, code: 'invalid_json' }));
      }
    });
    req.on('error', (error) => settle(reject, error));
  });
}

async function readObject(req) {
  const input = await readJson(req);
  if (input === null || typeof input !== 'object' || Array.isArray(input)) {
    throw Object.assign(new Error('a JSON object is required'), { status: 400, code: 'invalid_json_object' });
  }
  return input;
}

export function createLocalServer(options = {}) {
  const dbPath = options.dbPath ?? process.env.NEBULA_LOCAL_DB ?? join(HERE, 'data.json');
  const adminToken = options.adminToken ?? process.env.NEBULA_ADMIN_TOKEN ?? '';
  const allowedOrigins = new Set(
    (options.allowedOrigins ?? process.env.NEBULA_ALLOWED_ORIGINS ?? 'http://localhost:3000,http://127.0.0.1:3000')
      .split(',')
      .map((value) => value.trim())
      .filter(Boolean),
  );
  const seed = options.seed ?? true;
  const state = loadState(dbPath, seed);
  const hits = new Map();

  function persist() {
    mkdirSync(dirname(dbPath), { recursive: true });
    const temp = `${dbPath}.${process.pid}.tmp`;
    writeFileSync(temp, JSON.stringify(state, null, 2), 'utf8');
    renameSync(temp, dbPath);
  }

  function limited(ip) {
    const now = Date.now();
    // Drop expired buckets so a long-lived dev server does not grow forever.
    for (const [key, value] of hits) {
      if (now - value.start > RATE_WINDOW_MS) hits.delete(key);
    }
    const current = hits.get(ip);
    if (!current || now - current.start > RATE_WINDOW_MS) {
      hits.set(ip, { start: now, count: 1 });
      return false;
    }
    current.count += 1;
    return current.count > RATE_LIMIT;
  }

  function cors(req, res) {
    const origin = req.headers.origin;
    if (!origin) return true;
    if (!allowedOrigins.has(origin)) {
      fail(res, 403, 'origin_not_allowed', 'This origin is not allowed to call the local API.');
      return false;
    }
    res.setHeader('access-control-allow-origin', origin);
    res.setHeader('vary', 'origin');
    res.setHeader('access-control-allow-methods', 'GET, POST, PATCH, OPTIONS');
    res.setHeader('access-control-allow-headers', 'content-type, authorization');
    res.setHeader('access-control-max-age', '600');
    return true;
  }

  function requireAdmin(req, res) {
    if (!adminToken) {
      fail(res, 503, 'admin_disabled', 'Moderation is disabled: NEBULA_ADMIN_TOKEN is not set.');
      return false;
    }
    const header = req.headers.authorization ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!tokenMatches(adminToken, token)) {
      fail(res, 401, 'unauthorized', 'A valid moderation token is required.');
      return false;
    }
    return true;
  }

  async function handler(req, res) {
    const requestId = randomUUID();
    res.setHeader('x-request-id', requestId);
    if (!cors(req, res)) return;
    if (req.method === 'OPTIONS') {
      res.writeHead(204);
      res.end();
      return;
    }

    const ip = req.socket.remoteAddress ?? 'unknown';
    if (req.method !== 'GET' && limited(ip)) {
      fail(res, 429, 'rate_limited', 'Too many requests. Try again in a minute.', { retryAfter: 60 });
      return;
    }

    const url = new URL(req.url ?? '/', 'http://localhost');
    const path = url.pathname.replace(/\/+$/, '') || '/';

    if (path === '/health' && req.method === 'GET') {
      send(res, 200, {
        status: 'ok',
        service: 'nebula-local-api',
        posts: state.posts.filter((post) => post.status === 'approved').length,
        time: nowIso(),
      });
      return;
    }

    if (path === '/api/posts' && req.method === 'GET') {
      const chapter = url.searchParams.get('chapter');
      const limitRaw = Number(url.searchParams.get('limit') ?? '20');
      const limit = Number.isInteger(limitRaw) ? Math.min(Math.max(limitRaw, 1), 50) : 20;
      const before = url.searchParams.get('before');
      let items = state.posts.filter((post) => post.status === 'approved');
      if (chapter) items = items.filter((post) => post.chapter === chapter);
      if (before && !Number.isNaN(Date.parse(before))) {
        items = items.filter((post) => Date.parse(post.createdAt) < Date.parse(before));
      }
      items = items
        .sort((a, b) => Date.parse(b.createdAt) - Date.parse(a.createdAt))
        .slice(0, limit)
        .map(({ id, authorName, chapter: postChapter, title, body, createdAt }) => ({
          id,
          authorName,
          chapter: postChapter,
          title,
          body,
          createdAt,
        }));
      send(res, 200, { items, nextCursor: items.length === limit ? items.at(-1).createdAt : null });
      return;
    }

    const postById = path.match(/^\/api\/posts\/([0-9a-f-]{36})$/);
    if (postById && req.method === 'GET') {
      const post = state.posts.find((item) => item.id === postById[1] && item.status === 'approved');
      if (!post) {
        fail(res, 404, 'not_found', 'Post not found.');
        return;
      }
      const { id, authorName, chapter, title, body, createdAt } = post;
      send(res, 200, { id, authorName, chapter, title, body, createdAt });
      return;
    }

    if (path === '/api/posts' && req.method === 'POST') {
      let input;
      try {
        input = await readObject(req);
      } catch (error) {
        fail(res, error.status ?? 400, error.code ?? 'invalid_request', error.message);
        return;
      }
      const authorName = clean(input.authorName, { min: 2, max: 40 });
      const chapter = POST_CHAPTERS.has(input.chapter) ? input.chapter : null;
      const title = clean(input.title, { min: 4, max: 120 });
      const body = clean(input.body, { min: 20, max: 4000 });
      if (!authorName || !chapter || !title || !body) {
        fail(res, 400, 'validation_failed', 'authorName, chapter, title and body must be valid.');
        return;
      }
      const post = {
        id: randomUUID(),
        authorName,
        chapter,
        title,
        body,
        status: 'pending',
        createdAt: nowIso(),
      };
      state.posts.push(post);
      persist();
      send(res, 201, { id: post.id, status: post.status, createdAt: post.createdAt }, { location: `/api/posts/${post.id}` });
      return;
    }

    if (path === '/api/reports' && req.method === 'POST') {
      let input;
      try {
        input = await readObject(req);
      } catch (error) {
        fail(res, error.status ?? 400, error.code ?? 'invalid_request', error.message);
        return;
      }
      const post = state.posts.find((item) => item.id === input.postId);
      const reason = REPORT_REASONS.has(input.reason) ? input.reason : null;
      const note = input.note == null ? null : clean(input.note, { min: 1, max: 500 });
      if (!post || !reason) {
        fail(res, 400, 'validation_failed', 'postId and a known reason are required.');
        return;
      }
      const reporterHash = createHash('sha256').update(`${ip}:nebula-report`).digest('hex').slice(0, 16);
      const duplicate = state.reports.some((item) => item.postId === post.id && item.reporterHash === reporterHash);
      if (duplicate) {
        fail(res, 409, 'already_reported', 'This report was already recorded.');
        return;
      }
      state.reports.push({ id: randomUUID(), postId: post.id, reason, note, reporterHash, createdAt: nowIso() });
      persist();
      send(res, 202, { accepted: true });
      return;
    }

    if (path === '/api/feedback' && req.method === 'POST') {
      let input;
      try {
        input = await readObject(req);
      } catch (error) {
        fail(res, error.status ?? 400, error.code ?? 'invalid_request', error.message);
        return;
      }
      const rating = Number(input.rating);
      const build = clean(input.build, { min: 5, max: 32 });
      const chapter = input.chapter === 'full' ? 'full' : POST_CHAPTERS.has(input.chapter) ? input.chapter : null;
      const message = clean(input.message, { min: 10, max: 2000 });
      const locale = input.locale === 'en' ? 'en' : input.locale === 'ru' ? 'ru' : null;
      const contact = input.contact == null ? null : clean(input.contact, { min: 3, max: 120 });
      if (!Number.isInteger(rating) || rating < 1 || rating > 5 || !build || !chapter || !message || !locale) {
        fail(res, 400, 'validation_failed', 'rating, build, chapter, message and locale must be valid.');
        return;
      }
      state.feedback.push({ id: randomUUID(), build, chapter, rating, message, contact, locale, createdAt: nowIso() });
      persist();
      send(res, 202, { accepted: true });
      return;
    }

    if (path === '/api/newsletter' && req.method === 'POST') {
      let input;
      try {
        input = await readObject(req);
      } catch (error) {
        fail(res, error.status ?? 400, error.code ?? 'invalid_request', error.message);
        return;
      }
      if (input.consent !== true || !emailValid(input.email)) {
        fail(res, 400, 'validation_failed', 'A valid email and explicit consent are required.');
        return;
      }
      const email = input.email.trim().toLowerCase();
      const locale = input.locale === 'en' ? 'en' : 'ru';
      if (!state.newsletter.some((item) => item.email === email)) {
        state.newsletter.push({ id: randomUUID(), email, locale, createdAt: nowIso() });
        persist();
      }
      // Same response for new and existing addresses to avoid account enumeration.
      send(res, 202, { accepted: true });
      return;
    }

    if (path === '/api/admin/posts' && req.method === 'GET') {
      if (!requireAdmin(req, res)) return;
      const status = url.searchParams.get('status');
      const items = state.posts
        .filter((post) => !status || post.status === status)
        .sort((a, b) => Date.parse(b.createdAt) - Date.parse(a.createdAt));
      send(res, 200, { items });
      return;
    }

    const moderation = path.match(/^\/api\/admin\/posts\/([0-9a-f-]{36})$/);
    if (moderation && req.method === 'PATCH') {
      if (!requireAdmin(req, res)) return;
      let input;
      try {
        input = await readObject(req);
      } catch (error) {
        fail(res, error.status ?? 400, error.code ?? 'invalid_request', error.message);
        return;
      }
      const post = state.posts.find((item) => item.id === moderation[1]);
      if (!post) {
        fail(res, 404, 'not_found', 'Post not found.');
        return;
      }
      if (!['approved', 'rejected'].includes(input.status)) {
        fail(res, 400, 'validation_failed', 'status must be approved or rejected.');
        return;
      }
      if (post.status !== 'pending') {
        fail(res, 409, 'already_moderated', 'This post has already been moderated.');
        return;
      }
      post.status = input.status;
      persist();
      send(res, 200, { id: post.id, status: post.status });
      return;
    }

    if (path === '/api/posts' || path === '/api/reports' || path === '/api/feedback' || path === '/api/newsletter') {
      send(res, 405, { error: { code: 'method_not_allowed', message: 'Method not allowed.' } }, { allow: path === '/api/posts' ? 'GET, POST' : 'POST' });
      return;
    }

    fail(res, 404, 'not_found', 'No such endpoint.');
  }

  const server = createServer((req, res) => {
    handler(req, res).catch((error) => {
      console.error('local-api error', error);
      if (!res.headersSent) fail(res, 500, 'internal_error', 'Internal error.');
      else res.end();
    });
  });

  return { server, dbPath };
}

const isMain = Boolean(process.argv[1]) && import.meta.url === pathToFileURL(process.argv[1]).href;
if (isMain) {
  const port = Number(process.env.PORT ?? 8787);
  const { server, dbPath } = createLocalServer();
  server.listen(port, '127.0.0.1', () => {
    console.log(`NEBULA local API listening on http://127.0.0.1:${port}`);
    console.log(`data: ${dbPath}`);
    if (!process.env.NEBULA_ADMIN_TOKEN) console.log('moderation: disabled (set NEBULA_ADMIN_TOKEN to enable)');
  });
}
