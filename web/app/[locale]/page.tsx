import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ChapterPlate, DevlogEntry } from '@/components/plates';
import { FactGrid, Paragraphs, Section, SignalTrace } from '@/components/ui';
import { asset, chapters, devlogs, game, isLocale, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: locale === 'ru' ? 'NEBULA — Эхо потерянного сигнала' : 'NEBULA — Echoes of the Lost Signal',
    description: t(locale, 'meta.home'),
    alternates: { canonical: `/${locale}/`, languages: { ru: '/ru/', en: '/en/' } },
  };
}

export default async function HomePage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const latest = devlogs.slice(0, 2);
  return (
    <>
      <header className="hero">
        <div className="hero-media" aria-hidden="true">
          <img src="/assets/hero.webp" alt="" fetchPriority="high" />
        </div>
        <div className="hero-inner">
          <div className="shell">
            <div className="hero-grid">
              <div>
                <p className="hero-kicker">{t(locale, 'home.heroKicker')}</p>
                <h1>{t(locale, 'home.heroTitle')}</h1>
                <p className="hero-lede">{t(locale, 'home.heroLede')}</p>
                <div className="hero-actions">
                  <Link className="button" href={`/${locale}/chapters/`}>
                    {t(locale, 'home.playCta')}
                  </Link>
                  <Link className="button secondary" href={`/${locale}/encyclopedia/`}>
                    {t(locale, 'home.exploreCta')}
                  </Link>
                </div>
              </div>
              <aside className="hero-readout" aria-label={t(locale, 'home.factsTitle')}>
                <div className="readout-block">
                  <span>{t(locale, 'home.signalLabel')}</span>
                  <strong>{t(locale, 'home.signalValue')}</strong>
                  <small>{locale === 'ru' ? 'Повтор с 2066 года' : 'Repeating since 2066'}</small>
                </div>
                <div className="readout-block">
                  <span>{locale === 'ru' ? 'Маршрут' : 'Route'}</span>
                  <strong>{locale === 'ru' ? '3 главы' : '3 chapters'}</strong>
                  <small>{locale === 'ru' ? '60–120 минут' : '60–120 minutes'}</small>
                </div>
                <div className="readout-block">
                  <span>{locale === 'ru' ? 'Система' : 'System'}</span>
                  <strong>Godot 4.7.2</strong>
                  <small>Windows x64</small>
                </div>
              </aside>
            </div>
            <SignalTrace className="hero-trace" />
          </div>
        </div>
      </header>

      <div className="shell">
        <section className="home-intro">
          <div>
            <h2>{t(locale, 'home.synopsisTitle')}</h2>
            <p className="home-intro-aside">
              {locale === 'ru'
                ? '«Небула» молчит семнадцать лет. Сигнал повторяется каждые 92 дня. Внутри — двадцать восемь человек, которые так и не улетели.'
                : 'NEBULA has been silent for seventeen years. The signal repeats every 92 days. Inside: twenty-eight people who never left.'}
            </p>
          </div>
          <div>
            <Paragraphs text={tx(game.synopsis, locale)} />
            <div style={{ marginTop: '26px' }}>
              <Link className="inline-link" href={`/${locale}/about/`}>
                {locale === 'ru' ? 'Как устроен проект' : 'How the project is built'}
              </Link>
            </div>
          </div>
        </section>

        <div className="facts-strip">
          <FactGrid facts={game.facts} locale={locale} />
        </div>

        <Section
          title={t(locale, 'home.chaptersTitle')}
          lede={t(locale, 'home.chaptersLede')}
          action={
            <Link className="inline-link" href={`/${locale}/chapters/`}>
              {t(locale, 'common.allChapters')}
            </Link>
          }
        >
          <div className="grid-3">
            {chapters.map((chapter) => (
              <ChapterPlate key={chapter.id} chapter={chapter} locale={locale} compact />
            ))}
          </div>
        </Section>

        <Section
          title={t(locale, 'home.mechanicsTitle')}
          lede={t(locale, 'home.mechanicsLede')}
        >
          <div className="mechanics-grid">
            {game.mechanics.map((mechanic) => (
              <article className="mechanic" key={mechanic.id}>
                <img src={asset(`assets/icons/${mechanic.icon}.png`)} alt="" width={30} height={30} loading="lazy" />
                <h3>{tx(mechanic.title, locale)}</h3>
                <p>{tx(mechanic.body, locale)}</p>
              </article>
            ))}
          </div>
        </Section>

        <Section
          title={t(locale, 'home.devlogTitle')}
          lede={t(locale, 'home.devlogLede')}
          action={
            <Link className="inline-link" href={`/${locale}/devlog/`}>
              {locale === 'ru' ? 'Все записи' : 'All entries'}
            </Link>
          }
        >
          <div className="home-split">
            {latest.map((entry) => (
              <DevlogEntry key={entry.id} entry={entry} locale={locale} compact />
            ))}
          </div>
        </Section>
      </div>

      <section className="cta-band">
        <div className="shell cta-inner">
          <div>
            <h2>{locale === 'ru' ? 'Войдите в архив станции' : 'Enter the station archive'}</h2>
            <p>
              {locale === 'ru'
                ? 'Персонажи, отсеки, артефакты и термины собраны в одном месте — без спойлеров к финалу.'
                : 'Characters, compartments, artifacts and terms are collected in one place — without ending spoilers.'}
            </p>
          </div>
          <div className="cta-actions">
            <Link className="button dark" href={`/${locale}/characters/`}>
              {t(locale, 'nav.characters')}
            </Link>
            <Link className="button outline-dark" href={`/${locale}/downloads/`}>
              {t(locale, 'nav.downloads')}
            </Link>
          </div>
        </div>
      </section>
    </>
  );
}
