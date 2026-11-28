import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader } from '@/components/ui';
import { isLocale, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'privacy.title'),
    description: t(locale, 'privacy.lede'),
    alternates: { canonical: `/${locale}/privacy/`, languages: { ru: '/ru/privacy/', en: '/en/privacy/' } },
  };
}

export default async function PrivacyPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const ru = locale === 'ru';
  return (
    <>
      <PageHeader
        title={t(locale, 'privacy.title')}
        lede={t(locale, 'privacy.lede')}
        meta={<><span>{ru ? 'Обновлено' : 'Updated'} 28.11.2026</span><strong>v1</strong></>}
      />
      <div className="shell">
        <section className="legal">
          <h2>{ru ? 'Коротко' : 'In short'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Это статический сайт. У него нет аккаунтов, форм, аналитики, рекламы и сторонних скриптов. Мы не собираем персональные данные и не устанавливаем cookies.'
                : 'This is a static site. It has no accounts, forms, analytics, advertising or third-party scripts. We do not collect personal data and do not set cookies.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Чего сайт не делает' : 'What the site does not do'}</h2>
          <div className="prose">
            <ul>
              <li>{ru ? 'Не запускает Google Analytics, Plausible, Matomo или иные счётчики.' : 'No Google Analytics, Plausible, Matomo or other counters.'}</li>
              <li>{ru ? 'Не использует рекламные пиксели и ретаргетинг.' : 'No advertising pixels or retargeting.'}</li>
              <li>{ru ? 'Не загружает шрифты и скрипты с чужих CDN: все ресурсы лежат в сборке.' : 'No fonts or scripts from third-party CDNs: every asset ships with the build.'}</li>
              <li>{ru ? 'Не устанавливает cookies и не пишет в localStorage.' : 'No cookies and no localStorage writes.'}</li>
            </ul>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Локальные данные игры' : 'Local game data'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Игра хранит сохранения и настройки только на вашем компьютере, в папке %APPDATA%\\Godot\\app_userdata\\NEBULA. Эти файлы не отправляются никуда. Удалить их можно вручную или через меню игры.'
                : 'The game stores saves and settings only on your computer, in %APPDATA%\\Godot\\app_userdata\\NEBULA. Those files are never uploaded. You can delete them manually or from the in-game menu.'}
            </p>
            <p>
              {ru
                ? 'Сайт может кэшироваться браузером как обычная статическая страница. Этот кэш не содержит идентификаторов и очищается средствами браузера.'
                : 'The site may be cached by your browser like any static page. That cache contains no identifiers and is cleared through the browser.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Если сайт будет опубликован' : 'If the site is published'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Хостинг-провайдер может вести стандартные журналы доступа (IP-адрес, User-Agent, время запроса) для безопасности и диагностики. Мы не управляем этими журналами и не связываем их с людьми. При появлении домена этот раздел будет обновлён до запуска.'
                : 'A hosting provider may keep standard access logs (IP address, User-Agent, request time) for security and diagnostics. We do not control those logs and do not link them to individuals. If a domain is launched, this section will be updated before launch.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Будущий бэкенд' : 'Future backend'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'В репозитории есть SQL-миграции, совместимые с Supabase, и локальный адаптер, но production-база не подключена. Если появятся аккаунты, до запуска здесь будут описаны: какие поля хранятся, зачем, срок хранения, как удалить аккаунт и как работают права доступа.'
                : 'The repository contains Supabase-compatible SQL migrations and a local adapter, but no production database is connected. If accounts are added, this page will describe — before launch — which fields are stored, why, retention, account deletion and access rules.'}
            </p>
            <p>
              {ru
                ? 'Пароли в открытом виде не хранятся: аутентификация делегируется провайдеру с хешированием. Доступ к строкам ограничивается политиками RLS.'
                : 'Passwords are never stored in plain text: authentication is delegated to a provider that hashes them. Row access is restricted by RLS policies.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Ваши права' : 'Your rights'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Поскольку серверных персональных данных нет, единственные данные — локальные файлы игры. Вы можете просмотреть, изменить или удалить их в любой момент. Если вы считаете, что какие-то данные всё же были собраны, свяжитесь с владельцем репозитория.'
                : 'Because there is no server-side personal data, the only data is local game files. You may inspect, change or delete them at any time. If you believe some data was nevertheless collected, contact the repository owner.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Дети' : 'Children'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Проект не адресован детям младше 13 лет и не собирает их данные осознанно.'
                : 'The project is not directed at children under 13 and does not knowingly collect their data.'}
            </p>
          </div>
        </section>
      </div>
    </>
  );
}
