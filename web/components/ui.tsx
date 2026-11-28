import Link from 'next/link';
import type { ReactNode } from 'react';
import { tx, type Fact, type Locale, type LocalizedText } from '@/lib/content';
import { t } from '@/lib/i18n';

export function PageHeader({
  title,
  lede,
  meta,
  accent = 'var(--signal)',
}: {
  title: string;
  lede: string;
  meta?: ReactNode;
  accent?: string;
}) {
  return (
    <header className="page-head shell" style={{ ['--accent' as string]: accent }}>
      <div className="page-head-rule" aria-hidden="true" />
      <div className="page-head-text">
        <h1>{title}</h1>
        <p className="lede">{lede}</p>
      </div>
      {meta ? <div className="page-head-meta">{meta}</div> : null}
    </header>
  );
}

export function Section({
  id,
  title,
  lede,
  action,
  children,
  className = '',
}: {
  id?: string;
  title?: string;
  lede?: string;
  action?: ReactNode;
  children: ReactNode;
  className?: string;
}) {
  return (
    <section id={id} className={`section ${className}`.trim()}>
      {(title || action) && (
        <div className="section-head">
          <div>
            {title ? <h2>{title}</h2> : null}
            {lede ? <p className="section-lede">{lede}</p> : null}
          </div>
          {action ? <div className="section-action">{action}</div> : null}
        </div>
      )}
      {children}
    </section>
  );
}

export function FactGrid({ facts, locale }: { facts: Fact[]; locale: Locale }) {
  return (
    <dl className="fact-grid">
      {facts.map((fact) => (
        <div key={tx(fact.label, locale)} className="fact">
          <dt>{tx(fact.label, locale)}</dt>
          <dd>{tx(fact.value, locale)}</dd>
        </div>
      ))}
    </dl>
  );
}

export function Paragraphs({ text, className = 'prose' }: { text: string; className?: string }) {
  return (
    <div className={className}>
      {text
        .split(/\n\n+/)
        .filter(Boolean)
        .map((paragraph, index) => (
          <p key={index}>{paragraph}</p>
        ))}
    </div>
  );
}

export function SignalTrace({ className = '' }: { className?: string }) {
  return (
    <svg
      className={`signal-trace ${className}`.trim()}
      viewBox="0 0 720 90"
      role="img"
      aria-label="Резонансный след сигнала / signal resonance trace"
      preserveAspectRatio="none"
    >
      <g className="trace-grid" aria-hidden="true">
        <line x1="0" y1="22" x2="720" y2="22" />
        <line x1="0" y1="45" x2="720" y2="45" />
        <line x1="0" y1="68" x2="720" y2="68" />
        <line x1="120" y1="0" x2="120" y2="90" />
        <line x1="240" y1="0" x2="240" y2="90" />
        <line x1="360" y1="0" x2="360" y2="90" />
        <line x1="480" y1="0" x2="480" y2="90" />
        <line x1="600" y1="0" x2="600" y2="90" />
      </g>
      <path
        className="trace-line"
        d="M0 45 H34 L42 45 L47 43 L52 47 L58 45 L92 45 L100 45 L104 45 L109 40 L114 50 L119 45 L170 45 L178 45 L184 42 L189 48 L194 45 L240 45 L246 45 L252 30 L258 60 L264 45 L300 45 L309 45 L314 38 L319 52 L324 45 L360 45 L366 45 L371 20 L377 70 L383 45 L430 45 L438 45 L443 41 L448 49 L453 45 L500 45 L507 45 L512 33 L517 57 L522 45 L560 45 L568 45 L573 44 L578 46 L583 45 L620 45 L628 45 L633 36 L638 54 L643 45 L680 45 L688 45 L693 44 L698 46 L703 45 L720 45"
      />
      <path
        className="trace-pulse"
        d="M0 45 H34 L42 45 L47 43 L52 47 L58 45 L92 45 L100 45 L104 45 L109 40 L114 50 L119 45 L170 45 L178 45 L184 42 L189 48 L194 45 L240 45 L246 45 L252 30 L258 60 L264 45 L300 45 L309 45 L314 38 L319 52 L324 45 L360 45 L366 45 L371 20 L377 70 L383 45 L430 45 L438 45 L443 41 L448 49 L453 45 L500 45 L507 45 L512 33 L517 57 L522 45 L560 45 L568 45 L573 44 L578 46 L583 45 L620 45 L628 45 L633 36 L638 54 L643 45 L680 45 L688 45 L693 44 L698 46 L703 45 L720 45"
      />
    </svg>
  );
}

export function InlineLink({ href, children, className = '' }: { href: string; children: ReactNode; className?: string }) {
  return (
    <Link href={href} className={`inline-link ${className}`.trim()}>
      {children}
    </Link>
  );
}

export function LocalizedValue({ value, locale }: { value: LocalizedText | string; locale: Locale }) {
  return <>{tx(value, locale)}</>;
}

export function BackLink({ href, label }: { href: string; label: string }) {
  return (
    <Link href={href} className="back-link">
      {label}
    </Link>
  );
}

export function SmallCaps({ children }: { children: ReactNode }) {
  return <span className="smallcaps">{children}</span>;
}

export function localeHome(locale: Locale): string {
  return `/${locale}/`;
}

export function localeHref(locale: Locale, path: string): string {
  return `/${locale}${path.startsWith('/') ? path : `/${path}`}`;
}

export function uiLabel(locale: Locale, key: string): string {
  return t(locale, key);
}
