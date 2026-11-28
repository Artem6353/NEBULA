import Link from 'next/link';
import { game, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

const universe = [
  ['/chapters', 'nav.chapters'],
  ['/characters', 'nav.characters'],
  ['/locations', 'nav.locations'],
  ['/artifacts', 'nav.artifacts'],
  ['/encyclopedia', 'nav.encyclopedia'],
] as const;

const project = [
  ['/devlog', 'nav.devlog'],
  ['/media', 'nav.media'],
  ['/about', 'nav.about'],
  ['/downloads', 'nav.downloads'],
  ['/community', 'nav.community'],
] as const;

const legal = [
  ['/privacy', 'nav.privacy'],
  ['/terms', 'nav.terms'],
] as const;

export function SiteFooter({ locale }: { locale: Locale }) {
  return (
    <footer className="site-footer">
      <div className="shell footer-grid">
        <div className="footer-brand">
          <p className="footer-word">NEBULA</p>
          <p className="footer-tag">{t(locale, 'site.description')}</p>
          <p className="footer-version">
            {t(locale, 'footer.version')} {game.version} · {t(locale, 'footer.note')}
          </p>
        </div>
        <FooterColumn title={t(locale, 'footer.universe')} items={universe} locale={locale} />
        <FooterColumn title={t(locale, 'footer.project')} items={project} locale={locale} />
        <FooterColumn title={t(locale, 'footer.legal')} items={legal} locale={locale} />
      </div>
      <div className="shell footer-base">
        <span>© 2026 NEBULA. {locale === 'ru' ? 'Проприетарный проект.' : 'Proprietary project.'}</span>
        <span>{locale === 'ru' ? 'Сделано для людей, которые слушают тишину.' : 'Made for people who listen to silence.'}</span>
      </div>
    </footer>
  );
}

function FooterColumn({
  title,
  items,
  locale,
}: {
  title: string;
  items: readonly (readonly [string, string])[];
  locale: Locale;
}) {
  return (
    <div className="footer-col">
      <h2>{title}</h2>
      <ul>
        {items.map(([href, key]) => (
          <li key={href}>
            <Link href={`/${locale}${href}/`}>{t(locale, key)}</Link>
          </li>
        ))}
      </ul>
    </div>
  );
}
