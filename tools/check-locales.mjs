#!/usr/bin/env node
/** Verify en/ru parity and that every literal Loc.t() key used by scripts exists. */
import { readFile, readdir } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const localeDir = path.join(root, 'game', 'localization');

const flatten = (source, prefix = '', out = new Map()) => {
  for (const [key, value] of Object.entries(source)) {
    const full = prefix ? `${prefix}.${key}` : key;
    if (value && typeof value === 'object' && !Array.isArray(value)) flatten(value, full, out);
    else out.set(full, value);
  }
  return out;
};

const en = flatten(JSON.parse(await readFile(path.join(localeDir, 'en.json'), 'utf8')));
const ru = flatten(JSON.parse(await readFile(path.join(localeDir, 'ru.json'), 'utf8')));

let failed = false;
for (const [key, value] of en) {
  if (!ru.has(key)) { console.error(`missing ru key: ${key}`); failed = true; }
  else if (typeof value === 'string' && /\{\d\}/.test(value) && !/\{\d\}/.test(String(ru.get(key)))) {
    console.error(`placeholder mismatch: ${key}`); failed = true;
  }
}
for (const key of ru.keys()) if (!en.has(key)) { console.error(`missing en key: ${key}`); failed = true; }

async function walk(dir) {
  const entries = await readdir(dir, { withFileTypes: true });
  const files = [];
  for (const entry of entries) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) files.push(...(await walk(full)));
    else if (entry.name.endsWith('.gd')) files.push(full);
  }
  return files;
}

const used = new Set();
for (const file of await walk(path.join(root, 'game'))) {
  const source = await readFile(file, 'utf8');
  for (const match of source.matchAll(/Loc\.t\("([a-zA-Z0-9_.]+)"/g)) if (!match[1].endsWith('.')) used.add(match[1]);
}
for (const key of [...used].sort()) {
  if (!en.has(key)) { console.error(`used but not defined: ${key}`); failed = true; }
}

console.log(`locales: ${en.size} keys, ${used.size} literal keys referenced`);
process.exit(failed ? 1 : 0);
