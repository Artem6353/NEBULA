import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { ChapterPlate } from '@/components/plates';
import { PageHeader } from '@/components/ui';
import { chapters, isLocale, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'chapters.title'),
    description: t(locale, 'chapters.lede'),
    alternates: { canonical: `/${locale}/chapters/`, languages: { ru: '/ru/chapters/', en: '/en/chapters/' } },
  };
}

export default async function ChaptersPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  return (
    <>
      <PageHeader
        title={t(locale, 'chapters.title')}
        lede={t(locale, 'chapters.lede')}
        meta={
          <>
            <span>{String(chapters.length).padStart(2, '0')} {locale === 'ru' ? 'главы' : 'chapters'}</span>
            <strong>60–120 {t(locale, 'common.minutes')}</strong>
          </>
        }
      />
      <div className="shell" style={{ paddingTop: '38px' }}>
        <h2 className="visually-hidden">{t(locale, 'chapters.title')}</h2>
        {chapters.map((chapter) => (
          <ChapterPlate key={chapter.id} chapter={chapter} locale={locale} />
        ))}
      </div>
    </>
  );
}