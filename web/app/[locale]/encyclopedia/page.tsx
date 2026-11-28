import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader } from '@/components/ui';
import { encyclopedia, isLocale, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'encyclopedia.title'),
    description: t(locale, 'encyclopedia.lede'),
    alternates: { canonical: `/${locale}/encyclopedia/`, languages: { ru: '/ru/encyclopedia/', en: '/en/encyclopedia/' } },
  };
}

export default async function EncyclopediaPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const categories = ['place', 'technology', 'science', 'entity', 'concept'];

  return (
    <>
      <PageHeader
        title={t(locale, 'encyclopedia.title')}
        lede={t(locale, 'encyclopedia.lede')}
        meta={
          <>
            <span>{encyclopedia.length} {locale === 'ru' ? 'статей' : 'entries'}</span>
            <strong>{locale === 'ru' ? 'Без спойлеров' : 'Spoiler-free'}</strong>
          </>
        }
      />
      <div className="shell">
        <div className="section">
          {categories.map((category) => {
            const entries = encyclopedia.filter((entry) => entry.category === category);
            if (entries.length === 0) return null;
            return (
              <div key={category} style={{ marginBottom: '36px' }}>
                <div className="section-head">
                  <h2>{t(locale, `encyclopedia.categories.${category}`)}</h2>
                </div>
                <div className="entry-list">
                  {entries.map((entry) => (
                    <details className="entry" key={entry.id} id={entry.id}>
                      <summary>
                        <h3>{tx(entry.name, locale)}</h3>
                        <span className="entry-cat">{t(locale, `encyclopedia.categories.${entry.category}`)}</span>
                      </summary>
                      <div className="entry-body">
                        <p>{tx(entry.body, locale)}</p>
                      </div>
                    </details>
                  ))}
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </>
  );
}