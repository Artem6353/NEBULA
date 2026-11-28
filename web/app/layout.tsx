import type { Metadata } from 'next';
import type { ReactNode } from 'react';
import './globals.css';

export const metadata: Metadata = {
  metadataBase: new URL(process.env.NEXT_PUBLIC_SITE_URL ?? 'https://nebula.local'),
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

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="ru">
      <body>{children}</body>
    </html>
  );
}