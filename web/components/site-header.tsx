import Link from 'next/link';
import type { Locale } from '@/lib/content';
import { t } from '@/lib/i18n';
import { LocaleSwitch } from './locale-switch';

const primary = [
  ['/chapters', 'nav.chapters'],
  ['/characters', 'nav.characters'],
  ['/locations', 'nav.locations'],
  ['/artifacts', 'nav.artifacts'],
  ['/encyclopedia', 'nav.encyclopedia'],
  ['/devlog', 'nav.devlog'],
] as const;

const secondary = [
  ['/media', 'nav.media'],
  ['/about', 'nav.about'],
  ['/downloads', 'nav.downloads'],
  ['/community', 'nav.community'],
] as const;

export function SiteHeader({ locale }: { locale: Locale }) {
  return (
    <header className="site-header">
      <div className="shell header-inner">
        <Link href={`/${locale}/`} className="brand" aria-label={t(locale, 'nav.home')}>
          <img src="/assets/logo-mark.png" alt="" width={34} height={34} />
          <span className="brand-word">NEBULA</span>
          <span className="brand-tail">archive</span>
        </Link>

        <nav className="desktop-nav" aria-label={t(locale, 'nav.primary')}>
          {primary.map(([href, key]) => (
            <Link key={href} href={`/${locale}${href}/`}>
              {t(locale, key)}
            </Link>
          ))}
        </nav>

        <div className="header-tools">
          <LocaleSwitch locale={locale} label={t(locale, 'nav.language')} />
          <Link className="header-cta" href={`/${locale}/downloads/`}>
            {t(locale, 'nav.downloads')}
          </Link>
        </div>

        <details className="mobile-nav">
          <summary aria-label={t(locale, 'nav.menu')}>
            <span aria-hidden="true" />
            <span aria-hidden="true" />
          </summary>
          <div className="mobile-panel">
            <nav aria-label={t(locale, 'nav.primary')}>
              {[...primary, ...secondary].map(([href, key]) => (
                <Link key={href} href={`/${locale}${href}/`}>
                  {t(locale, key)}
                </Link>
              ))}
            </nav>
            <LocaleSwitch locale={locale} label={t(locale, 'nav.language')} />
          </div>
        </details>
      </div>
    </header>
  );
}
