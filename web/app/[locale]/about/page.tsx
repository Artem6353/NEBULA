import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader, Section } from '@/components/ui';
import { characters, devlogs, game, isLocale, locations, puzzles, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'about.title'),
    description: t(locale, 'about.lede'),
    alternates: { canonical: `/${locale}/about/`, languages: { ru: '/ru/about/', en: '/en/about/' } },
  };
}

export default async function AboutPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const ru = locale === 'ru';

  return (
    <>
      <PageHeader
        title={t(locale, 'about.title')}
        lede={t(locale, 'about.lede')}
        meta={
          <>
            <span>{game.version}</span>
            <strong>NEBULA</strong>
          </>
        }
      />
      <div className="shell">
        <div className="about-grid">
          <h2>{t(locale, 'about.processTitle')}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Игра и сайт выросли из одного каталога content/: главы, персонажи, локации, артефакты, записи и энциклопедия описаны в JSON и синхронизируются в Godot и Next.js одной командой. Это убирает расхождения между тем, что написано на сайте, и тем, что лежит в игре.'
                : 'The game and the site grow from a single content/ directory: chapters, characters, locations, artifacts, logs and encyclopedia entries are authored in JSON and synchronised into Godot and Next.js by one command. That removes drift between what the site says and what the game contains.'}
            </p>
            <p>
              {ru
                ? `Проверки идут на трёх уровнях: валидатор ссылок между JSON-файлами, headless-набор из 70 проверок в Godot (контент, сохранения, все восемь загадок, сборка уровней, переходы глав) и статическая сборка сайта с проверкой типов. Всё, что можно проверить автоматически, проверяется до отчёта, а не после.`
                : `Verification runs at three levels: a cross-reference validator over the JSON files, a headless Godot suite of 70 checks (content, saves, all eight puzzles, level construction, chapter transitions) and a typed static build of the site. Anything that can be checked automatically is checked before the report, not after.`}
            </p>
            <p>
              {ru
                ? `Текущий объём: ${characters.length} персонажей, ${locations.length} локаций, ${puzzles.length} загадок на восьми механиках, ${devlogs.length} записи дневника. Целевая длительность — 60–120 минут; внешний хронометраж пока не проводился.`
                : `Current scope: ${characters.length} characters, ${locations.length} locations, ${puzzles.length} puzzles across eight mechanics, ${devlogs.length} devlog entries. The design target is 60–120 minutes; no external timed run has validated it yet.`}
            </p>
          </div>
        </div>

        <div className="about-grid">
          <h2>{t(locale, 'about.techTitle')}</h2>
          <div className="prose">
            <ul className="check-list">
              <li>Godot 4.7.2 · GDScript · gl_compatibility · Windows x64</li>
              <li>Blender 5.3 · GLB-модульные детали станции · headless-сборка</li>
              <li>GIMP 3.2 · .xcf-исходники персонажей, логотипа и UI-кита</li>
              <li>Next.js 16 · React 19 · TypeScript · static export</li>
              <li>Node.js 24 · один синхронизатор контента · валидатор ссылок</li>
              <li>Python 3.13 · процедурная генерация аудио и текстур</li>
              <li>SQL-миграции, совместимые с Supabase · RLS · локальный адаптер</li>
            </ul>
          </div>
        </div>

        <div className="about-grid">
          <h2>{t(locale, 'about.aiTitle')}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Часть кода, текстов и процедурных ассетов создана с помощью ИИ-инструментов под редакцией человека. Это не скрывается: в отчёте проекта перечислено, что именно сгенерировано, а что сделано вручную. Все решения о геймплее, структуре и тоне принимались автором проекта.'
                : 'Part of the code, writing and procedural assets was produced with AI tools under human editing. This is not hidden: the project report lists what was generated and what was made by hand. All gameplay, structure and tone decisions were made by the project author.'}
            </p>
            <p>
              {ru
                ? 'ИИ не использовался для генерации чужих ассетов, голосов или музыки. В проекте нет сторонних изображений, шрифтов и звуков: всё либо нарисовано процедурно, либо сгенерировано для NEBULA.'
                : 'AI was not used to generate third-party assets, voices or music. The project contains no external images, fonts or sounds: everything was either drawn procedurally or generated for NEBULA.'}
            </p>
          </div>
        </div>

        <div className="about-grid">
          <h2>{t(locale, 'about.scopeTitle')}</h2>
          <div className="prose">
            <p>
              {ru
                ? 'Проект изолирован: он не публикуется, не разворачивается на production-хостинге и не подключается к рабочим базам данных. Сайт собирается статически и запускается локально. Игра собирается в Windows-бинарник и не распространяется.'
                : 'The project is isolated: it is not published, not deployed to production hosting, and not connected to live databases. The site builds statically and runs locally. The game builds to a Windows binary and is not distributed.'}
            </p>
            <p>
              {ru
                ? 'Известные ограничения: стилизованная процедурная графика вместо живописного концепт-арта, нет озвучки, поддерживается только Windows, английская и русская локализация написаны вручную и не проходили носительскую вычитку.'
                : 'Known limitations: stylised procedural art rather than painterly concept art, no voice acting, Windows only, and the English and Russian localisation was written by hand without native-speaker proofreading.'}
            </p>
          </div>
        </div>

        <Section title={ru ? 'Открытые вопросы' : 'Open questions'} lede={ru ? 'То, что честнее назвать, чем замолчать.' : 'Things better named than left unsaid.'}>
          <div className="prose">
            <p>
              {ru
                ? 'Публичный релиз, домен и магазин не настроены. Сообщество не открыто. Баланс сложности проверен только внутренними прохождениями. Если проект пойдёт дальше, эти пункты — первые в очереди.'
                : 'Public release, domain and storefront are not configured. The community is not open. Difficulty balance has only been checked through internal playthroughs. If the project continues, these are first in line.'}
            </p>
          </div>
        </Section>
      </div>
    </>
  );
}