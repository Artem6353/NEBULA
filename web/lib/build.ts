import { readFileSync } from 'node:fs';
import path from 'node:path';

export interface BuildInfo {
  version: string;
  filename: string;
  sizeBytes: number;
  sha256: string;
  builtAt: string;
  engine: string;
  platform: string;
}

export const buildInfo: BuildInfo | null = (() => {
  try {
    return JSON.parse(readFileSync(path.join(process.cwd(), 'content', 'build.json'), 'utf8')) as BuildInfo;
  } catch {
    return null;
  }
})();

export const formatBytes = (bytes: number): string => {
  if (bytes < 1000) return `${bytes} B`;
  if (bytes < 1000 * 1000) return `${(bytes / 1000).toFixed(1)} KB`;
  return `${(bytes / 1_000_000).toFixed(1)} MB`;
};