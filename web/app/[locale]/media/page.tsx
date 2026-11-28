import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader, Section } from '@/components/ui';
import { asset, isLocale, locations, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'media.title'),
    description: t(locale, 'media.lede'),
    alternates: { canonical: `/${locale}/media/`, languages: { ru: '/ru/media/', en: '/en/media/' } },
  };
}

const tracks = [
  { file: 'ring-ambience.wav', title: { ru: 'Стыковочное кольцо', en: 'Docking ring' }, length: '0:16' },
  { file: 'hydroponics-ambience.wav', title: { ru: 'Гидропоника', en: 'Hydroponics' }, length: '0:16' },
  { file: 'core-ambience.wav', title: { ru: 'Ядро сигнала', en: 'Signal core' }, length: '0:16' },
];

export default async function MediaPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  return (
    <>
      <PageHeader
        title={t(locale, 'media.title')}
        lede={t(locale, 'media.lede')}
        meta={
          <>
            <span>{locations.length} {locale === 'ru' ? 'кадров' : 'stills'} · 3 {locale === 'ru' ? 'трека' : 'tracks'}</span>
            <strong>16-bit · mono</strong>
          </>
        }
      />
      <div className="shell">
        <Section title={t(locale, 'media.stills')}>
          <div className="stills-grid">
            {locations.map((location) => (
              <figure className="still" key={location.id}>
                <img src={asset(location.image)} alt={tx(location.name, locale)} loading="lazy" />
                <figcaption>
                  <span>{tx(location.name, locale)}</span>
                  <span>{location.chapter.replace('chapter-', '0')}</span>
                </figcaption>
              </figure>
            ))}
          </div>
        </Section>

        <Section title={t(locale, 'media.audio')} lede={t(locale, 'media.audioNote')}>
          <div className="audio-grid">
            {tracks.map((track) => (
              <article className="audio-card" key={track.file}>
                <h3>{tx(track.title, locale)}</h3>
                <p>WAV · 44.1 kHz · {track.length}</p>
                <audio controls preload="metadata" aria-label={`${tx(track.title, locale)} — ${track.length}`} src={`/audio/${track.file}`}>
                  {locale === 'ru' ? 'Ваш браузер не поддерживает аудио.' : 'Your browser does not support audio.'}
                </audio>
              </article>
            ))}
          </div>
        </Section>

        <Section title={t(locale, 'media.art')} lede={t(locale, 'media.artNote')}>
          <div className="art-pair">
            <figure className="art-frame">
              <img src="/assets/logo-banner.png" alt={locale === 'ru' ? 'Логотип NEBULA' : 'NEBULA logo'} loading="lazy" />
            </figure>
            <figure className="art-frame">
              <img src="/assets/logo-mark.png" alt={locale === 'ru' ? 'Знак станции' : 'Station mark'} loading="lazy" />
            </figure>
          </div>
        </Section>
      </div>
    </>
  );
}