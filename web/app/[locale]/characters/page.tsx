import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { CharacterPlate } from '@/components/plates';
import { PageHeader } from '@/components/ui';
import { characters, isLocale, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'characters.title'),
    description: t(locale, 'characters.lede'),
    alternates: { canonical: `/${locale}/characters/`, languages: { ru: '/ru/characters/', en: '/en/characters/' } },
  };
}

export default async function CharactersPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  return (
    <>
      <PageHeader
        title={t(locale, 'characters.title')}
        lede={t(locale, 'characters.lede')}
        meta={
          <>
            <span>{characters.length} {locale === 'ru' ? 'голосов в архиве' : 'voices in the archive'}</span>
            <strong>2049–2066</strong>
          </>
        }
      />
      <div className="shell" style={{ paddingTop: '38px' }}>
        <h2 className="visually-hidden">{t(locale, 'characters.title')}</h2>
        <div className="grid-2 wide">
          {characters.map((character) => (
            <CharacterPlate key={character.id} character={character} locale={locale} />
          ))}
        </div>
      </div>
    </>
  );
}