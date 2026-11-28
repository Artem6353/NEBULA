export const dynamic = 'force-static';

import type { MetadataRoute } from 'next';
import { chapters, locales } from '@/lib/content';
import { siteUrl } from '@/lib/site';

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
  if (!siteUrl) return [];
  return locales.flatMap((locale) =>
    paths.map((path) => ({
      url: `${siteUrl}/${locale}${path}`,
      lastModified: '2026-11-28',
    })),
  );
}
