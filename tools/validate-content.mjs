#!/usr/bin/env node
/**
 * Cross-reference validator for the content graph and generated assets.
 * Run after sync-content; exits non-zero on any broken reference.
 */
import { readFile, readdir } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const content = path.join(root, 'content');
const errors = [];

const readJson = async (file) => JSON.parse(await readFile(path.join(content, file), 'utf8'));

function check(condition, message) {
  if (!condition) errors.push(message);
}

async function main() {
  const game = await readJson('game.json');
  const chapters = game.chapters ?? [];
  const characters = await readJson('characters.json');
  const locations = await readJson('locations.json');
  const artifacts = await readJson('artifacts.json');
  const story = await readJson('story.json');
  const puzzles = await readJson('puzzles.json');
  const encyclopedia = await readJson('encyclopedia.json');

  const ids = (list) => new Set(list.map((entry) => entry.id));
  const characterIds = ids(characters);
  const locationIds = ids(locations);
  const artifactIds = ids(artifacts);
  const storyIds = ids(story);
  const puzzleIds = ids(puzzles);
  const chapterIds = ids(chapters);

  for (const chapter of chapters) {
    for (const location of chapter.locations ?? []) check(locationIds.has(location), `chapter ${chapter.id}: unknown location ${location}`);
    for (const puzzle of chapter.puzzles ?? []) check(puzzleIds.has(puzzle), `chapter ${chapter.id}: unknown puzzle ${puzzle}`);
    for (const character of chapter.characters ?? []) check(characterIds.has(character), `chapter ${chapter.id}: unknown character ${character}`);
  }
  for (const entry of game.chapters ?? []) {
    for (const puzzle of entry.puzzles ?? []) check(puzzleIds.has(puzzle), `game.json chapter ${entry.id}: unknown puzzle ${puzzle}`);
  }
  for (const artifact of artifacts) {
    check(locationIds.has(artifact.location), `artifact ${artifact.id}: unknown location ${artifact.location}`);
    if (artifact.log) check(storyIds.has(artifact.log), `artifact ${artifact.id}: unknown log ${artifact.log}`);
  }
  for (const log of story) {
    if (log.character) check(characterIds.has(log.character), `log ${log.id}: unknown character ${log.character}`);
    for (const next of log.links ?? []) check(storyIds.has(next), `log ${log.id}: unknown linked log ${next}`);
  }
  for (const puzzle of puzzles) {
    check(chapterIds.has(puzzle.chapter), `puzzle ${puzzle.id}: unknown chapter ${puzzle.chapter}`);
  }
  for (const entry of encyclopedia) {
    if (entry.location) check(locationIds.has(entry.location), `encyclopedia ${entry.id}: unknown location ${entry.location}`);
  }

  const levelDir = path.join(content, 'levels');
  const levels = (await readdir(levelDir)).filter((file) => file.endsWith('.json'));
  check(levels.length === 3, `expected 3 levels, found ${levels.length}`);
  for (const file of levels) {
    const level = JSON.parse(await readFile(path.join(levelDir, file), 'utf8'));
    const name = path.basename(file, '.json');
    check(level.id === name, `level ${file}: id ${level.id} does not match file name`);
    for (const door of level.doors ?? []) {
      if (door.requires) check(puzzleIds.has(door.requires), `level ${name}: door ${door.id} requires unknown puzzle ${door.requires}`);
    }
    for (const item of level.interactables ?? []) {
      if (item.type === 'terminal') check(storyIds.has(item.log), `level ${name}: terminal ${item.id} reads unknown log ${item.log}`);
      if (item.type === 'artifact') check(artifactIds.has(item.artifact), `level ${name}: artifact ${item.id} unknown ${item.artifact}`);
      if (item.type === 'puzzle') check(puzzleIds.has(item.puzzle), `level ${name}: ${item.id} unknown puzzle ${item.puzzle}`);
    }
    for (const trigger of level.triggers ?? []) {
      if (trigger.next) check(chapterIds.has(trigger.next), `level ${name}: trigger ${trigger.id} goes to unknown chapter ${trigger.next}`);
    }
    check(level.rooms?.length > 0, `level ${name}: no rooms`);
  }

  const assetChecks = [
    ...characters.map((c) => `game/assets/sprites/portraits/${c.id}.png`),
    ...locations.map((l) => `game/assets/textures/locations/${l.id}.png`),
  ];
  for (const asset of assetChecks) check(existsSync(path.join(root, asset)), `missing asset ${asset}`);

  const levels2 = [];
  for (const chapter of chapters) {
    levels2.push(`game/data/levels/${chapter.id}.json`);
  }
  for (const file of levels2) {
    if (chapterIds.has(path.basename(file, '.json'))) check(existsSync(path.join(root, file)), `missing synced level ${file}`);
  }

  if (errors.length) {
    console.error(`content validation failed (${errors.length})`);
    for (const error of errors) console.error(` - ${error}`);
    process.exit(1);
  }
  console.log(`content validation OK: ${chapters.length} chapters, ${puzzles.length} puzzles, ${artifacts.length} artifacts, ${story.length} logs, ${levels.length} levels`);
}

main().catch((error) => {
  console.error(`validator crashed: ${error.stack}`);
  process.exit(1);
});
