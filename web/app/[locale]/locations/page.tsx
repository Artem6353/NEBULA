import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { LocationPlate } from '@/components/plates';
import { PageHeader } from '@/components/ui';
import { chapters, isLocale, locations, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'locations.title'),
    description: t(locale, 'locations.lede'),
    alternates: { canonical: `/${locale}/locations/`, languages: { ru: '/ru/locations/', en: '/en/locations/' } },
  };
}

export default async function LocationsPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  return (
    <>
      <PageHeader
        title={t(locale, 'locations.title')}
        lede={t(locale, 'locations.lede')}
        meta={
          <>
            <span>{locations.length} {locale === 'ru' ? 'отсеков' : 'compartments'}</span>
            <strong>3 {locale === 'ru' ? 'сектора' : 'sectors'}</strong>
          </>
        }
      />
      <div className="shell">
        {chapters.map((chapter) => {
          const rooms = locations.filter((entry) => entry.chapter === chapter.id);
          if (rooms.length === 0) return null;
          return (
            <section className="section" key={chapter.id}>
              <div className="section-head">
                <h2>{tx(chapter.name, locale)}</h2>
                <div className="section-action">
                  <span className="chapter-label">{rooms.length} {locale === 'ru' ? 'отсека' : 'compartments'}</span>
                </div>
              </div>
              <div className="grid-2">
                {rooms.map((room) => (
                  <LocationPlate key={room.id} entry={room} locale={locale} />
                ))}
              </div>
            </section>
          );
        })}
      </div>
    </>
  );
}
