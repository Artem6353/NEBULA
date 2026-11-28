#!/usr/bin/env node
/**
 * Single source of truth: /content. Copies it into the game and the site.
 * Fails loudly if a required file is missing so a broken build cannot ship silently.
 */
import { cp, mkdir, readFile, writeFile, readdir, stat } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const contentDir = path.join(root, 'content');
const targets = [path.join(root, 'game', 'data'), path.join(root, 'web', 'content')];

const required = [
  'game.json', 'characters.json', 'locations.json', 'artifacts.json',
  'story.json', 'encyclopedia.json', 'puzzles.json', 'news.json', 'devlogs.json',
];

async function main() {
  if (!existsSync(contentDir)) throw new Error('content/ directory is missing');
  const entries = await readdir(contentDir);
  for (const file of required) {
    if (!entries.includes(file)) throw new Error(`required content file missing: ${file}`);
  }
  for (const target of targets) {
    await mkdir(target, { recursive: true });
    for (const entry of entries) {
      const from = path.join(contentDir, entry);
      const to = path.join(target, entry);
      const info = await stat(from);
      if (info.isDirectory()) {
        await cp(from, to, { recursive: true, force: true });
      } else {
        const body = await readFile(from, 'utf8');
        await writeFile(to, body, 'utf8');
      }
    }
    console.log(`synced content -> ${path.relative(root, target)}`);
  }
  const counts = await Promise.all(
    ['characters.json', 'locations.json', 'artifacts.json', 'story.json', 'puzzles.json'].map(async (file) => {
      const data = JSON.parse(await readFile(path.join(contentDir, file), 'utf8'));
      return `${file}: ${data.length}`;
    }),
  );
  console.log(`content counts -> ${counts.join(', ')}`);
}

main().catch((error) => {
  console.error(`content sync failed: ${error.message}`);
  process.exit(1);
});
