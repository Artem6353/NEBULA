import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { DevlogEntry } from '@/components/plates';
import { PageHeader } from '@/components/ui';
import { devlogs, isLocale, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'devlog.title'),
    description: t(locale, 'devlog.lede'),
    alternates: { canonical: `/${locale}/devlog/`, languages: { ru: '/ru/devlog/', en: '/en/devlog/' } },
  };
}

export default async function DevlogPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  return (
    <>
      <PageHeader
        title={t(locale, 'devlog.title')}
        lede={t(locale, 'devlog.lede')}
        meta={
          <>
            <span>{devlogs.length} {locale === 'ru' ? 'записи' : 'entries'}</span>
            <strong>2026</strong>
          </>
        }
      />
      <div className="shell">
        <h2 className="visually-hidden">{t(locale, 'devlog.title')}</h2>
        <div style={{ paddingTop: '12px' }}>
          {devlogs.map((entry) => {
            const words = tx(entry.body, locale).split(/\s+/).length;
            const minutes = Math.max(3, Math.round(words / 180));
            return (
              <div key={entry.id}>
                <DevlogEntry entry={entry} locale={locale} />
                <p className="chapter-label" style={{ marginTop: '-16px', marginBottom: '26px' }}>
                  {minutes} {t(locale, 'devlog.reading')}
                </p>
              </div>
            );
          })}
        </div>
      </div>
    </>
  );
}