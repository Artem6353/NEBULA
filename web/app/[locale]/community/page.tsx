import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader, Section } from '@/components/ui';
import { formatDate, isLocale, news, tx, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'community.title'),
    description: t(locale, 'community.lede'),
    alternates: { canonical: `/${locale}/community/`, languages: { ru: '/ru/community/', en: '/en/community/' } },
  };
}

const tagLabel: Record<string, { ru: string; en: string }> = {
  project: { ru: 'проект', en: 'project' },
  engine: { ru: 'движок', en: 'engine' },
  art: { ru: 'арт', en: 'art' },
  web: { ru: 'сайт', en: 'web' },
  release: { ru: 'релиз', en: 'release' },
};

export default async function CommunityPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const ru = locale === 'ru';
  const sorted = [...news].sort((a, b) => b.date.localeCompare(a.date));

  return (
    <>
      <PageHeader
        title={t(locale, 'community.title')}
        lede={t(locale, 'community.lede')}
        meta={
          <>
            <span>{sorted.length} {ru ? 'передач' : 'transmissions'}</span>
            <strong>{ru ? 'Каналы закрыты' : 'Channels closed'}</strong>
          </>
        }
      />
      <div className="shell">
        <div className="section" style={{ paddingBottom: '30px' }}>
          <div className="build-card">
            <div className="build-main">
              <span className="tag-not-published">{ru ? 'Статус: закрыто' : 'Status: closed'}</span>
              <h2>{t(locale, 'community.statusTitle')}</h2>
              <p className="build-note">{t(locale, 'community.statusBody')}</p>
            </div>
            <dl className="build-side">
              <div><dt>Discord</dt><dd>{ru ? 'не открыт' : 'not open'}</dd></div>
              <div><dt>{ru ? 'Рассылка' : 'Newsletter'}</dt><dd>{ru ? 'не открыта' : 'not open'}</dd></div>
              <div><dt>{ru ? 'Соцсети' : 'Social'}</dt><dd>{ru ? 'не открыты' : 'not open'}</dd></div>
              <div><dt>{ru ? 'Поддержка' : 'Support'}</dt><dd>{ru ? 'через владельца репозитория' : 'via the repository owner'}</dd></div>
            </dl>
          </div>
        </div>

        <Section title={t(locale, 'community.logTitle')} lede={ru ? 'Короткие записи о ходе проекта. Без обещаний дат.' : 'Short notes on the project’s progress. No date promises.'}>
          <div className="entry-list">
            {sorted.map((item) => (
              <article className="devlog-entry" key={item.id}>
                <header className="devlog-head">
                  <time dateTime={item.date}>{formatDate(item.date, locale)}</time>
                  <span className="devlog-tags"><span>{tagLabel[item.tag]?.[locale] ?? item.tag}</span></span>
                </header>
                <div>
                  <h3>{tx(item.title, locale)}</h3>
                  <p className="devlog-excerpt">{tx(item.excerpt, locale)}</p>
                  <p className="devlog-excerpt">{tx(item.body, locale)}</p>
                </div>
              </article>
            ))}
          </div>
        </Section>

        <Section title={ru ? 'Правила будущих каналов' : 'Rules for future channels'}>
          <div className="prose">
            <ul>
              <li>{ru ? 'Спойлеры к финалу — только под явной пометкой.' : 'Ending spoilers only behind an explicit warning.'}</li>
              <li>{ru ? 'Никакой травли, доксинга и обсуждения личных данных.' : 'No harassment, doxxing or discussion of personal data.'}</li>
              <li>{ru ? 'Критика приветствуется; аргументы важнее тона.' : 'Criticism is welcome; arguments matter more than tone.'}</li>
              <li>{ru ? 'Фан-арт и разборы можно публиковать со ссылкой на проект.' : 'Fan art and analysis may be published with a link to the project.'}</li>
            </ul>
          </div>
        </Section>
      </div>
    </>
  );
}
