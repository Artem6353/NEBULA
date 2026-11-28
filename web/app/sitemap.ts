export const dynamic = 'force-static';

import type { MetadataRoute } from 'next';
import { chapters, locales } from '@/lib/content';

const base = process.env.NEXT_PUBLIC_SITE_URL ?? 'https://nebula.local';

const paths = [
  '/',
  '/chapters/',
  ...chapters.map((chapter) => `/chapters/${chapter.codename}/`),
  '/characters/',
  '/locations/',
  '/artifacts/',
  '/encyclopedia/',
  '/devlog/',
  '/media/',
  '/about/',
  '/downloads/',
  '/community/',
  '/privacy/',
  '/terms/',
];

export default function sitemap(): MetadataRoute.Sitemap {
  return locales.flatMap((locale) =>
    paths.map((path) => ({
      url: `${base}/${locale}${path}`,
      lastModified: '2026-11-28',
    })),
  );
}