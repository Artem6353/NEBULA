import type { Metadata } from 'next';
import type { ReactNode } from 'react';
import { notFound } from 'next/navigation';
import '../globals.css';
import { SiteFooter } from '@/components/site-footer';
import { SiteHeader } from '@/components/site-header';
import { isLocale, locales } from '@/lib/content';
import { t } from '@/lib/i18n';
import { siteUrl } from '@/lib/site';

export const metadata: Metadata = {
  ...(siteUrl ? { metadataBase: new URL(siteUrl) } : {}),
  title: {
    default: 'NEBULA — Echoes of the Lost Signal',
    template: '%s — NEBULA',
  },
  description:
    'An atmospheric sci-fi adventure about NEBULA station, a signal that repeats every 92 days, and the crew that never left.',
  applicationName: 'NEBULA',
  openGraph: {
    type: 'website',
    siteName: 'NEBULA',
    images: [{ url: '/assets/og.png', width: 1200, height: 630, alt: 'NEBULA — Echoes of the Lost Signal' }],
  },
  twitter: { card: 'summary_large_image', images: ['/assets/og.png'] },
  icons: { icon: '/assets/logo-mark.png' },
};

export function generateStaticParams() {
  return locales.map((locale) => ({ locale }));
}

export default async function LocaleLayout({
  children,
  params,
}: {
  children: ReactNode;
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  return (
    <html lang={locale}>
      <body>
        <a className="skip-link" href="#content">
          {t(locale, 'site.skip')}
        </a>
        <SiteHeader locale={locale} />
        <main id="content">{children}</main>
        <SiteFooter locale={locale} />
      </body>
    </html>
  );
}
