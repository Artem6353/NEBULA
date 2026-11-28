import { readFileSync } from 'node:fs';
import path from 'node:path';

export type Locale = 'ru' | 'en';
export const locales: Locale[] = ['ru', 'en'];
export const defaultLocale: Locale = 'ru';
export const isLocale = (value: string): value is Locale => value === 'ru' || value === 'en';

export type LocalizedText = { ru: string; en: string };
export type Fact = { label: LocalizedText; value: LocalizedText | string };

export interface Chapter {
  id: string;
  order: number;
  name: LocalizedText;
  codename: string;
  palette: string[];
  summary: LocalizedText;
  beats: LocalizedText[];
  locations: string[];
  puzzles: string[];
  duration: LocalizedText;
}

export interface Character {
  id: string;
  name: LocalizedText;
  role: LocalizedText;
  status: LocalizedText;
  age?: number;
  portrait: string;
  accent: string;
  bio: LocalizedText;
  quote: LocalizedText;
  spoiler?: number;
}

export interface LocationEntry {
  id: string;
  chapter: string;
  name: LocalizedText;
  subtitle: LocalizedText;
  accent: string;
  body: LocalizedText;
  facts: Fact[];
  image: string;
}

export interface Artifact {
  id: string;
  name: LocalizedText;
  type: string;
  chapter: string;
  location: string;
  icon: string;
  body: LocalizedText;
  journal: LocalizedText;
}

export interface StoryLog {
  id: string;
  chapter: string;
  type: string;
  speaker: string;
  title: LocalizedText;
  location: string;
  codeDigits?: string[];
  body: LocalizedText;
}

export interface EncyclopediaEntry {
  id: string;
  category: string;
  name: LocalizedText;
  body: LocalizedText;
}

export interface Devlog {
  id: string;
  date: string;
  title: LocalizedText;
  tags: string[];
  body: LocalizedText;
}

export interface NewsItem {
  id: string;
  date: string;
  tag: string;
  title: LocalizedText;
  excerpt: LocalizedText;
  body: LocalizedText;
}

export interface Puzzle {
  id: string;
  chapter: string;
  mechanic: string;
  title: LocalizedText;
  brief: LocalizedText;
  hint: LocalizedText;
}

export interface Mechanic {
  id: string;
  icon: string;
  title: LocalizedText;
  body: LocalizedText;
}

export interface GameInfo {
  slug: string;
  title: LocalizedText;
  shortTitle: LocalizedText;
  version: string;
  status: LocalizedText;
  tagline: LocalizedText;
  synopsis: LocalizedText;
  facts: Fact[];
  mechanics: Mechanic[];
  chapters: Chapter[];
  puzzles: string[];
  endings: { id: string; name: LocalizedText; body: LocalizedText }[];
}

const contentDir = path.join(process.cwd(), 'content');

function readJson<T>(file: string): T {
  return JSON.parse(readFileSync(path.join(contentDir, file), 'utf8')) as T;
}

export const game = readJson<GameInfo>('game.json');
export const chapters = [...game.chapters].sort((a, b) => a.order - b.order);
export const characters = readJson<Character[]>('characters.json');
export const locations = readJson<LocationEntry[]>('locations.json');
export const artifacts = readJson<Artifact[]>('artifacts.json');
export const story = readJson<StoryLog[]>('story.json');
export const encyclopedia = readJson<EncyclopediaEntry[]>('encyclopedia.json');
export const devlogs = readJson<Devlog[]>('devlogs.json');
export const news = readJson<NewsItem[]>('news.json');
export const puzzles = readJson<Puzzle[]>('puzzles.json');

export const tx = (value: LocalizedText | string | undefined, locale: Locale): string => {
  if (value == null) return '';
  if (typeof value === 'string') return value;
  return value[locale] || value.en || value.ru || '';
};

export const asset = (relative: string): string => {
  let value = relative.replace(/^\/+/, '');
  if (
    (value.startsWith('assets/locations/') || value.startsWith('assets/portraits/')) &&
    value.endsWith('.png')
  ) {
    value = value.replace(/\.png$/, '.webp');
  }
  return '/' + value;
};

export const chapterById = (id: string): Chapter | undefined => chapters.find((chapter) => chapter.id === id);
export const chapterBySlug = (slug: string): Chapter | undefined => chapters.find((chapter) => chapter.codename === slug);
export const locationsByChapter = (chapterId: string): LocationEntry[] => locations.filter((entry) => entry.chapter === chapterId);
export const charactersForChapter = (chapterId: string): Character[] => {
  const chapter = chapterById(chapterId);
  if (!chapter) return [];
  const locationIds = new Set(chapter.locations);
  const logSpeakers = new Set(story.filter((log) => locationIds.has(log.location)).map((log) => log.speaker));
  return characters.filter((character) => logSpeakers.has(character.id) || (character.id === 'kai-renner' && chapterId === 'chapter-1'));
};

export const artifactsByChapter = (chapterId: string): Artifact[] => artifacts.filter((item) => item.chapter === chapterId);
export const locationById = (id: string): LocationEntry | undefined => locations.find((entry) => entry.id === id);

export const formatDate = (value: string, locale: Locale): string => {
  const date = new Date(value + 'T00:00:00Z');
  return new Intl.DateTimeFormat(locale === 'ru' ? 'ru-RU' : 'en-GB', {
    day: '2-digit',
    month: 'long',
    year: 'numeric',
    timeZone: 'UTC',
  }).format(date);
};