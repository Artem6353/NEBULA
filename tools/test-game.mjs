#!/usr/bin/env node
// Run the Godot headless suite and turn its RESULT line into a reliable exit code.
// Usage: node tools/test-game.mjs [--log reports/godot-tests.log]
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const defaultGodot = 'C:\\Users\\artem\\Desktop\\Godot\\Godot_v4.7.2-stable_win64_console.exe';
const godot = process.env.GODOT_BIN || defaultGodot;

if (!existsSync(godot)) {
  console.error(`Godot console binary not found: ${godot}`);
  console.error('Set GODOT_BIN to the Godot 4.7.2 console executable.');
  process.exit(2);
}

const logIndex = process.argv.indexOf('--log');
const logPath = logIndex >= 0 && process.argv[logIndex + 1]
  ? resolve(repo, process.argv[logIndex + 1])
  : join(repo, 'reports', 'godot-tests.log');

console.log(`Running Godot headless suite with ${godot}`);
const result = spawnSync(godot, ['--headless', '--path', join(repo, 'game'), 'res://tests/test_scene.tscn'], {
  encoding: 'utf8',
  maxBuffer: 16 * 1024 * 1024,
});
const output = (result.stdout || '') + (result.stderr || '');
process.stdout.write(output);

mkdirSync(dirname(logPath), { recursive: true });
writeFileSync(logPath, output, 'utf8');
console.log(`\nLog written to ${logPath}`);

if (/RESULT: PASS/.test(output) && /TESTS: \d+ checks, 0 failures/.test(output)) {
  console.log('Godot suite: PASS (engine exit code ignored if it only reports shutdown leaks).');
  process.exit(0);
}
console.error(`Godot suite: FAIL (engine exit code ${result.status ?? 'null'}).`);
process.exit(1);
