import Link from 'next/link';
import {
  asset,
  formatDate,
  locationsByChapter,
  tx,
  type Artifact,
  type Chapter,
  type Character,
  type Devlog,
  type Locale,
  type LocationEntry,
  type Puzzle,
} from '@/lib/content';
import { t } from '@/lib/i18n';
import { Paragraphs, SignalTrace } from './ui';

const ROMAN = ['I', 'II', 'III', 'IV'] as const;

export function ChapterPlate({ chapter, locale, compact = false }: { chapter: Chapter; locale: Locale; compact?: boolean }) {
  const rooms = locationsByChapter(chapter.id);
  const cover = rooms[0]?.image;
  return (
    <Link
      href={`/${locale}/chapters/${chapter.codename}/`}
      className={`chapter-plate${compact ? ' is-compact' : ''}`}
      style={{ ['--accent' as string]: chapter.palette[2] }}
    >
      <div className="chapter-plate-media">
        {cover ? <img src={asset(cover)} alt="" loading={compact ? 'lazy' : 'eager'} /> : null}
        <span className="chapter-numeral" aria-hidden="true">{ROMAN[chapter.order - 1]}</span>
        <span className="chapter-duration">{tx(chapter.duration, locale)}</span>
      </div>
      <div className="chapter-plate-body">
        <p className="chapter-label">{t(locale, 'common.chapter')} {ROMAN[chapter.order - 1]} · {rooms.length} {locale === 'ru' ? 'отсека' : 'compartments'}</p>
        <h2>{tx(chapter.name, locale).replace(/^(Глава|Chapter)\s+[IVX]+\s+—\s+/, '')}</h2>
        <p className="chapter-summary">{tx(chapter.summary, locale)}</p>
        <div className="palette-row" aria-hidden="true">
          {chapter.palette.map((color) => (
            <span key={color} style={{ background: color }} />
          ))}
        </div>
        <span className="plate-link">{locale === 'ru' ? 'Смотреть главу' : 'View chapter'}</span>
      </div>
    </Link>
  );
}

export function CharacterPlate({ character, locale }: { character: Character; locale: Locale }) {
  return (
    <article className="character-plate" style={{ ['--accent' as string]: character.accent }}>
      <div className="character-portrait">
        <img src={asset(character.portrait)} alt={tx(character.name, locale)} loading="lazy" />
      </div>
      <div className="character-body">
        <div className="character-heading">
          <h3>{tx(character.name, locale)}</h3>
          <span className="status-dot">{tx(character.status, locale)}</span>
        </div>
        <p className="character-role">{tx(character.role, locale)}{character.age ? ` · ${character.age}` : ''}</p>
        <p className="character-bio">{tx(character.bio, locale)}</p>
        <blockquote>{tx(character.quote, locale)}</blockquote>
      </div>
    </article>
  );
}

export function LocationPlate({ entry, locale, detailed = false }: { entry: LocationEntry; locale: Locale; detailed?: boolean }) {
  return (
    <article className={`location-plate${detailed ? ' is-detailed' : ''}`} style={{ ['--accent' as string]: entry.accent }}>
      <div className="location-media">
        <img src={asset(entry.image)} alt="" loading="lazy" />
        <span className="location-subtitle">{tx(entry.subtitle, locale)}</span>
      </div>
      <div className="location-body">
        <h3>{tx(entry.name, locale)}</h3>
        <p>{tx(entry.body, locale)}</p>
        <dl className="location-facts">
          {entry.facts.slice(0, 3).map((fact) => (
            <div key={tx(fact.label, locale)}>
              <dt>{tx(fact.label, locale)}</dt>
              <dd>{tx(fact.value, locale)}</dd>
            </div>
          ))}
        </dl>
      </div>
    </article>
  );
}

export function ArtifactTile({ artifact, locale }: { artifact: Artifact; locale: Locale }) {
  const typeKey = `artifacts.type.${artifact.type}`;
  const typeLabel = t(locale, typeKey);
  return (
    <article className="artifact-tile" id={artifact.id}>
      <header className="artifact-head">
        <img src={asset(`assets/icons/${artifact.icon}.png`)} alt="" width={36} height={36} loading="lazy" />
        <span className="artifact-type">{typeLabel === typeKey ? artifact.type : typeLabel}</span>
        <span className="artifact-chapter">{ROMAN[Number(artifact.chapter.slice(-1)) - 1]}</span>
      </header>
      <h3>{tx(artifact.name, locale)}</h3>
      <p className="artifact-body">{tx(artifact.body, locale)}</p>
      <p className="artifact-journal"><span>{t(locale, 'common.journal')}</span>{tx(artifact.journal, locale)}</p>
    </article>
  );
}

export function PuzzleRow({ puzzle, index, locale }: { puzzle: Puzzle; index: number; locale: Locale }) {
  return (
    <li className="puzzle-row">
      <span className="puzzle-index" aria-hidden="true">{String(index + 1).padStart(2, '0')}</span>
      <div>
        <h3>{tx(puzzle.title, locale)}</h3>
        <p>{tx(puzzle.brief, locale)}</p>
      </div>
      <span className="puzzle-mechanic">{puzzle.mechanic.replace(/-/g, ' ')}</span>
    </li>
  );
}

export function DevlogEntry({ entry, locale, compact = false }: { entry: Devlog; locale: Locale; compact?: boolean }) {
  return (
    <article className={`devlog-entry${compact ? ' compact' : ''}`} id={entry.id}>
      <header className="devlog-head">
        <time dateTime={entry.date}>{formatDate(entry.date, locale)}</time>
        <span className="devlog-tags">{entry.tags.map((tag) => <span key={tag}>{tag}</span>)}</span>
      </header>
      <h3>{tx(entry.title, locale)}</h3>
      {compact ? (
        <p className="devlog-excerpt">{tx(entry.body, locale).split(/\n\n+/)[0]}</p>
      ) : (
        <Paragraphs text={tx(entry.body, locale)} />
      )}
      {compact ? (
        <Link href={`/${locale}/devlog/#${entry.id}`} className="plate-link">
          {t(locale, 'common.readMore')}
        </Link>
      ) : null}
    </article>
  );
}

export function SignalBlock({ title, value, note }: { title: string; value: string; note?: string }) {
  return (
    <div className="signal-block">
      <span>{title}</span>
      <strong>{value}</strong>
      {note ? <small>{note}</small> : null}
    </div>
  );
}

export function TraceFooter() {
  return <SignalTrace className="trace-footer" />;
}