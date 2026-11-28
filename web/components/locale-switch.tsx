'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import type { Locale } from '@/lib/content';

export function LocaleSwitch({ locale, label }: { locale: Locale; label: string }) {
  const pathname = usePathname() || `/${locale}/`;
  const rest = pathname.replace(/^\/(ru|en)(?=\/|$)/, '') || '/';
  return (
    <div className="locale-switch" role="group" aria-label={label}>
      {(['ru', 'en'] as Locale[]).map((code) => (
        <Link
          key={code}
          href={`/${code}${rest === '/' ? '/' : rest}`}
          hrefLang={code}
          lang={code}
          aria-current={code === locale ? 'true' : undefined}
          className={code === locale ? 'is-current' : undefined}
        >
          {code === 'ru' ? 'RU' : 'EN'}
        </Link>
      ))}
    </div>
  );
}
