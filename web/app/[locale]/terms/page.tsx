import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader } from '@/components/ui';
import { isLocale, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'terms.title'),
    description: t(locale, 'terms.lede'),
    alternates: { canonical: `/${locale}/terms/`, languages: { ru: '/ru/terms/', en: '/en/terms/' } },
  };
}

export default async function TermsPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const ru = locale === 'ru';
  return (
    <>
      <PageHeader
        title={t(locale, 'terms.title')}
        lede={t(locale, 'terms.lede')}
        meta={<><span>{ru ? 'Обновлено' : 'Updated'} 28.11.2026</span><strong>v1</strong></>}
      />
      <div className="shell">
        <section className="legal">
          <h2>{ru ? 'Лицензия' : 'License'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'NEBULA — проприетарный проект. Полный текст лицензии находится в файле LICENSE.md в репозитории. Кратко: просмотр и локальный запуск разрешены, распространение, переработка, коммерческое использование и повторная публикация файлов — нет.'
                : 'NEBULA is a proprietary project. The full licence is in LICENSE.md in the repository. In short: viewing and running it locally is allowed; redistribution, modification, commercial use and re-publication of the files are not.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Статус' : 'Status'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Это незавершённая версия в разработке. Функции, контент и совместимость могут меняться без предупреждения. Сборка предоставляется «как есть», без гарантий пригодности для какой-либо цели.'
                : 'This is an unfinished work in progress. Features, content and compatibility may change without notice. The build is provided “as is”, without warranty of fitness for any purpose.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Вымышленный контент' : 'Fictional content'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Станция, экипаж, корпорации и события вымышлены. Любые совпадения с реальными людьми и организациями случайны. Научные допущения подчинены драматургии, а не инженерной точности.'
                : 'The station, crew, corporations and events are fictional. Any resemblance to real people or organisations is coincidental. Scientific assumptions serve the drama, not engineering accuracy.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Использование ИИ' : 'AI use'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Часть кода, текстов и процедурных ассетов создана с помощью ИИ-инструментов и отредактирована человеком. Проект не содержит сгенерированных голосов реальных людей и чужих ассетов. Подробности — в отчёте проекта.'
                : 'Part of the code, writing and procedural assets was produced with AI tools and edited by a human. The project contains no generated voices of real people and no third-party assets. Details are in the project report.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Сторонние товарные знаки' : 'Third-party trademarks'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Godot, Blender, GIMP, Next.js, React, Supabase и другие названия принадлежат их владельцам. Упоминание не означает одобрения или партнёрства.'
                : 'Godot, Blender, GIMP, Next.js, React, Supabase and other names belong to their owners. Mention does not imply endorsement or partnership.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Ответственность' : 'Liability'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'В максимальной степени, допускаемой законом, автор не несёт ответственности за убытки, возникшие из использования или невозможности использования проекта. Вы запускаете сборку на свой риск и делаете резервные копии важных данных.'
                : 'To the fullest extent permitted by law, the author is not liable for damages arising from the use or inability to use the project. You run the build at your own risk and keep backups of important data.'}
            </p>
          </div>
        </section>

        <section className="legal">
          <h2>{ru ? 'Изменения' : 'Changes'}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Условия могут обновляться вместе с проектом. Актуальная версия всегда на этой странице; дата указана вверху.'
                : 'These terms may be updated with the project. The current version is always on this page; the date is shown above.'}
            </p>
          </div>
        </section>
      </div>
    </>
  );
}
