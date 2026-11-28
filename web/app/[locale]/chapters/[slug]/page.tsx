import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { CharacterPlate, LocationPlate, PuzzleRow } from '@/components/plates';
import { BackLink, PageHeader, Section } from '@/components/ui';
import {
  asset,
  chapterBySlug,
  chapters,
  charactersForChapter,
  isLocale,
  locationsByChapter,
  puzzles,
  tx,
  type Locale,
} from '@/lib/content';
import { t } from '@/lib/i18n';

export function generateStaticParams() {
  return chapters.map((chapter) => ({ slug: chapter.codename }));
}

const titleOf = (name: string) => name.replace(/^(Глава|Chapter)\s+[IVX]+\s+—\s+/, '');

export async function generateMetadata({
  params,
}: {
  params: Promise<{ locale: string; slug: string }>;
}): Promise<Metadata> {
  const { locale, slug } = await params;
  const chapter = chapterBySlug(slug);
  if (!isLocale(locale) || !chapter) return {};
  return {
    title: titleOf(tx(chapter.name, locale)),
    description: tx(chapter.summary, locale),
    alternates: {
      canonical: `/${locale}/chapters/${slug}/`,
      languages: { ru: `/ru/chapters/${slug}/`, en: `/en/chapters/${slug}/` },
    },
  };
}

export default async function ChapterPage({
  params,
}: {
  params: Promise<{ locale: string; slug: string }>;
}) {
  const { locale: raw, slug } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const chapter = chapterBySlug(slug);
  if (!chapter) notFound();
  const rooms = locationsByChapter(chapter.id);
  const cover = rooms[0]?.image;
  const chapterPuzzles = puzzles.filter((puzzle) => puzzle.chapter === chapter.id);
  const people = charactersForChapter(chapter.id);
  const nextChapter = chapters[chapters.findIndex((item) => item.id === chapter.id) + 1];

  return (
    <>
      <header className="chapter-hero">
        <div className="chapter-hero-media" aria-hidden="true">
          {cover ? <img src={asset(cover)} alt="" /> : null}
        </div>
        <div className="shell chapter-hero-inner">
          <BackLink href={`/${locale}/chapters/`} label={t(locale, 'common.allChapters')} />
          <p className="chapter-label">{t(locale, 'common.chapter')} {chapter.order} · {tx(chapter.duration, locale)}</p>
          <h1>{titleOf(tx(chapter.name, locale))}</h1>
          <p className="lede">{tx(chapter.summary, locale)}</p>
          <div className="chapter-palette" aria-hidden="true">
            {chapter.palette.map((color) => (
              <span key={color} style={{ background: color }} />
            ))}
          </div>
          <div className="chapter-meta-row">
            <span>{rooms.length} {locale === 'ru' ? 'отсека' : 'compartments'}</span>
            <span>{chapterPuzzles.length} {locale === 'ru' ? 'загадки' : 'puzzles'}</span>
            <span>{tx(chapter.duration, locale)}</span>
          </div>
        </div>
      </header>

      <div className="shell">
        <Section title={t(locale, 'chapters.beatsTitle')}>
          <ol className="beat-list">
            {chapter.beats.map((beat, index) => (
              <li key={index}>
                <span className="beat-index">{String(index + 1).padStart(2, '0')}</span>
                <span>{tx(beat, locale)}</span>
              </li>
            ))}
          </ol>
        </Section>

        <Section title={t(locale, 'chapters.locationsTitle')}>
          <div className="grid-2">
            {rooms.map((room) => (
              <LocationPlate key={room.id} entry={room} locale={locale} />
            ))}
          </div>
        </Section>

        <Section title={t(locale, 'chapters.puzzlesTitle')}>
          <ul className="puzzle-list">
            {chapterPuzzles.map((puzzle, index) => (
              <PuzzleRow key={puzzle.id} puzzle={puzzle} index={index} locale={locale} />
            ))}
          </ul>
        </Section>

        {people.length > 0 ? (
          <Section title={t(locale, 'chapters.peopleTitle')}>
            <div className="grid-2 wide">
              {people.map((character) => (
                <CharacterPlate key={character.id} character={character} locale={locale} />
              ))}
            </div>
          </Section>
        ) : null}

        <div className="section" style={{ display: 'flex', justifyContent: 'space-between', gap: '24px', flexWrap: 'wrap' }}>
          <Link className="inline-link" href={`/${locale}/chapters/`}>
            {t(locale, 'common.allChapters')}
          </Link>
          {nextChapter ? (
            <Link className="inline-link" href={`/${locale}/chapters/${nextChapter.codename}/`}>
              {tx(nextChapter.name, locale)}
            </Link>
          ) : (
            <Link className="inline-link" href={`/${locale}/downloads/`}>
              {t(locale, 'nav.downloads')}
            </Link>
          )}
        </div>
      </div>
    </>
  );
}
