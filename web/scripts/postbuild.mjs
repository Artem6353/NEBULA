import { copyFileSync, existsSync } from 'node:fs';

const source = new URL('../public/404.html', import.meta.url);
const target = new URL('../out/404.html', import.meta.url);

if (!existsSync(source)) {
  throw new Error('public/404.html is missing');
}
copyFileSync(source, target);
