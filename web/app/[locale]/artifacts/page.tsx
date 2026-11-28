import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { ArtifactTile } from '@/components/plates';
import { PageHeader } from '@/components/ui';
import { artifacts, chapters, isLocale, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'artifacts.title'),
    description: t(locale, 'artifacts.lede'),
    alternates: { canonical: `/${locale}/artifacts/`, languages: { ru: '/ru/artifacts/', en: '/en/artifacts/' } },
  };
}

export default async function ArtifactsPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  return (
    <>
      <PageHeader
        title={t(locale, 'artifacts.title')}
        lede={t(locale, 'artifacts.lede')}
        meta={
          <>
            <span>{artifacts.length} {locale === 'ru' ? 'предметов' : 'objects'}</span>
            <strong>3 {locale === 'ru' ? 'главы' : 'chapters'}</strong>
          </>
        }
      />
      <div className="shell">
        {chapters.map((chapter) => {
          const items = artifacts.filter((artifact) => artifact.chapter === chapter.id);
          if (items.length === 0) return null;
          return (
            <section className="section" key={chapter.id}>
              <div className="section-head">
                <h2>{tx(chapter.name, locale)}</h2>
                <div className="section-action">
                  <span className="chapter-label">{items.length} {locale === 'ru' ? 'артефакта' : 'artifacts'}</span>
                </div>
              </div>
              <div className="artifact-grid">
                {items.map((artifact) => (
                  <ArtifactTile key={artifact.id} artifact={artifact} locale={locale} />
                ))}
              </div>
            </section>
          );
        })}
      </div>
    </>
  );
}
