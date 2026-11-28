import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { PGlite } from '@electric-sql/pglite';

const migration = readFileSync(fileURLToPath(new URL('../migrations/0001_init.sql', import.meta.url)), 'utf8');
const USER_A = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const USER_B = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
let db;

before(async () => {
  db = new PGlite();
  await db.exec(`
    create schema auth;
    create table auth.users (id uuid primary key);
    create or replace function auth.uid()
    returns uuid language sql stable
    as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
  `);
  await db.exec(migration);
  await db.exec('grant usage on schema auth to anon, authenticated;');
  await db.query('insert into auth.users (id) values ($1), ($2)', [USER_A, USER_B]);
});

after(async () => {
  await db.close();
});

async function asRole(role, userId, fn) {
  await db.exec('begin');
  if (userId) {
    await db.query("select set_config('request.jwt.claim.sub', $1, true)", [userId]);
  } else {
    await db.query("select set_config('request.jwt.claim.sub', '', true)");
  }
  await db.exec(`set local role ${role}`);
  try {
    const value = await fn();
    await db.exec('commit');
    return value;
  } catch (error) {
    await db.exec('rollback');
    throw error;
  }
}

async function insertPost(userId = USER_A) {
  return asRole('authenticated', userId, async () => {
    const result = await db.query(
      `insert into public.community_posts (author_id, author_name, chapter, title, body)
       values ($1, 'Тестер', 'chapter-1', 'Запись из теста RLS', 'Достаточно длинный текст, чтобы пройти ограничение длины тела записи.')
       returning id, status, created_at`,
      [userId],
    );
    return result.rows[0];
  });
}

test('migration enables RLS on all public tables', async () => {
  const result = await db.query(`
    select relname, relrowsecurity
    from pg_class
    where relnamespace = 'public'::regnamespace
      and relkind = 'r'
    order by relname
  `);
  const tables = ['community_posts', 'community_reports', 'newsletter_signups', 'playtest_feedback', 'profiles', 'save_snapshots'];
  assert.deepEqual(result.rows.map((row) => row.relname), tables);
  for (const row of result.rows) assert.equal(row.relrowsecurity, true, row.relname);

  const policies = await db.query("select distinct tablename from pg_policies where schemaname = 'public'");
  assert.deepEqual(policies.rows.map((row) => row.tablename).sort(), tables);
});

test('anonymous visitors cannot write community posts', async () => {
  await assert.rejects(
    asRole('anon', null, () =>
      db.query(
        `insert into public.community_posts (author_name, chapter, title, body)
         values ('Аноним', 'general', 'Запись без автора', 'Этот текст не должен попасть в таблицу без авторизации.') `,
      ),
    ),
  );
});

test('authors can create pending posts, but cannot spoof or self-approve', async () => {
  const created = await insertPost(USER_A);
  assert.equal(created.status, 'pending');

  await assert.rejects(
    asRole('authenticated', USER_B, () =>
      db.query(
        `insert into public.community_posts (author_id, author_name, chapter, title, body)
         values ($1, 'Чужой', 'general', 'Подмена автора', 'Эта запись пытается выдать себя за другого пользователя.')
        `,
        [USER_A],
      ),
    ),
    (error) => error.code === '42501',
  );

  await assert.rejects(
    asRole('authenticated', USER_A, () =>
      db.query("update public.community_posts set status = 'approved' where id = $1", [created.id]),
    ),
    (error) => error.code === '42501',
  );

  const edited = await asRole('authenticated', USER_A, () =>
    db.query("update public.community_posts set title = 'Отредактированная запись' where id = $1 returning title", [created.id]),
  );
  assert.equal(edited.rows[0].title, 'Отредактированная запись');
});

test('pending posts stay private; approval exposes them to anon', async () => {
  const created = await insertPost(USER_A);
  const anonBefore = await asRole('anon', null, () => db.query('select id from public.community_posts'));
  assert.equal(anonBefore.rows.length, 0);

  await db.query("update public.community_posts set status = 'approved' where id = $1", [created.id]);
  const anonAfter = await asRole('anon', null, () => db.query('select id from public.community_posts'));
  assert.equal(anonAfter.rows.length, 1);
  assert.equal(anonAfter.rows[0].id, created.id);
});

test('profiles are publicly readable and owner-writable', async () => {
  await asRole('authenticated', USER_A, () =>
    db.query("insert into public.profiles (id, handle, locale) values ($1, 'keeper_01', 'ru')", [USER_A]),
  );

  const anon = await asRole('anon', null, () => db.query('select handle, locale from public.profiles'));
  assert.deepEqual(anon.rows, [{ handle: 'keeper_01', locale: 'ru' }]);

  const other = await asRole('authenticated', USER_B, () =>
    db.query("update public.profiles set handle = 'stolen' where id = $1 returning id", [USER_A]),
  );
  assert.equal(other.rows.length, 0);

  await assert.rejects(
    asRole('authenticated', USER_B, () =>
      db.query("insert into public.profiles (id, handle) values ($1, 'intruder')", [USER_A]),
    ),
    (error) => error.code === '42501',
  );

  await assert.rejects(
    asRole('authenticated', USER_B, () =>
      db.query("insert into public.profiles (id, handle) values ($1, 'Bad Handle!')", [USER_B]),
    ),
    (error) => error.code === '23514',
  );
});

test('cloud saves are isolated per user', async () => {
  const checksum = 'a'.repeat(64);
  await asRole('authenticated', USER_A, () =>
    db.query(
      "insert into public.save_snapshots (user_id, slot, payload, checksum) values ($1, 1, $2::jsonb, $3)",
      [USER_A, JSON.stringify({ chapter: 2, echo: true }), checksum],
    ),
  );

  const own = await asRole('authenticated', USER_A, () => db.query('select slot from public.save_snapshots'));
  assert.equal(own.rows.length, 1);

  const other = await asRole('authenticated', USER_B, () => db.query('select slot from public.save_snapshots'));
  assert.equal(other.rows.length, 0);

  await assert.rejects(
    asRole('authenticated', USER_B, () =>
      db.query(
        "insert into public.save_snapshots (user_id, slot, payload, checksum) values ($1, 2, '{}', $2)",
        [USER_A, checksum],
      ),
    ),
    (error) => error.code === '42501',
  );
});

test('feedback and newsletter accept anonymous writes but expose no reads', async () => {
  await asRole('anon', null, () =>
    db.query(
      `insert into public.playtest_feedback (build, chapter, rating, message, locale)
       values ('0.9.0-rc1', 'full', 4, 'Достаточно длинный отзыв для проверки ограничения длины.', 'ru')`,
    ),
  );

  await assert.rejects(
    asRole('anon', null, () =>
      db.query(
        `insert into public.playtest_feedback (build, chapter, rating, message)
         values ('0.9.0-rc1', 'full', 9, 'Некорректный рейтинг должен быть отклонён базой.')`,
      ),
    ),
    (error) => error.code === '23514',
  );

  await asRole('anon', null, () =>
    db.query("insert into public.newsletter_signups (email, locale, consent) values ('reader@example.com', 'en', true)"),
  );

  await assert.rejects(
    asRole('anon', null, () => db.query('select * from public.playtest_feedback')),
    (error) => error.code === '42501',
  );

  await assert.rejects(
    asRole('anon', null, () => db.query('select * from public.newsletter_signups')),
    (error) => error.code === '42501',
  );

  await assert.rejects(
    asRole('anon', null, () =>
      db.query("insert into public.newsletter_signups (email, consent) values ('reader@example.com', true)"),
    ),
    (error) => error.code === '23505',
  );
});

test('reports are owner-scoped and unique per post', async () => {
  const post = await insertPost(USER_A);
  await db.query("update public.community_posts set status = 'approved' where id = $1", [post.id]);

  await asRole('authenticated', USER_A, () =>
    db.query("insert into public.community_reports (post_id, reporter_id, reason) values ($1, $2, 'spoiler')", [post.id, USER_A]),
  );

  await assert.rejects(
    asRole('authenticated', USER_A, () =>
      db.query("insert into public.community_reports (post_id, reporter_id, reason) values ($1, $2, 'spam')", [post.id, USER_A]),
    ),
    (error) => error.code === '23505',
  );

  const own = await asRole('authenticated', USER_A, () => db.query('select reason from public.community_reports'));
  assert.deepEqual(own.rows, [{ reason: 'spoiler' }]);

  const other = await asRole('authenticated', USER_B, () => db.query('select reason from public.community_reports'));
  assert.equal(other.rows.length, 0);
});

test('updated_at trigger touches edited rows', async () => {
  const post = await insertPost(USER_A);
  const before = await db.query('select updated_at from public.community_posts where id = $1', [post.id]);
  await new Promise((resolve) => setTimeout(resolve, 20));
  await asRole('authenticated', USER_A, () =>
    db.query("update public.community_posts set body = 'Обновлённый текст записи, достаточно длинный для повторной проверки.' where id = $1", [post.id]),
  );
  const afterUpdate = await db.query('select updated_at from public.community_posts where id = $1', [post.id]);
  assert.ok(new Date(afterUpdate.rows[0].updated_at) > new Date(before.rows[0].updated_at));
});