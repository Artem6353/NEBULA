import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { PageHeader, Section } from '@/components/ui';
import { buildInfo, formatBytes } from '@/lib/build';
import { game, isLocale, type Locale } from '@/lib/content';
import { t } from '@/lib/i18n';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    title: t(locale, 'downloads.title'),
    description: t(locale, 'downloads.lede'),
    alternates: { canonical: `/${locale}/downloads/`, languages: { ru: '/ru/downloads/', en: '/en/downloads/' } },
  };
}

export default async function DownloadsPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale: raw } = await params;
  if (!isLocale(raw)) notFound();
  const locale: Locale = raw;
  const ru = locale === 'ru';
  return (
    <>
      <PageHeader
        title={t(locale, 'downloads.title')}
        lede={t(locale, 'downloads.lede')}
        meta={
          <>
            <span>{t(locale, 'footer.version')} {game.version}</span>
            <strong>Windows x64</strong>
          </>
        }
      />
      <div className="shell">
        <div className="section" style={{ paddingBottom: '36px' }}>
          <div className="build-card">
            <div className="build-main">
              <span className="tag-not-published">{t(locale, 'downloads.notPublished')}</span>
              <h2>{t(locale, 'downloads.buildTitle')}</h2>
              <p className="build-note">
                {ru
                  ? 'Сборка существует локально в репозитории проекта и не выложена ни на один хостинг. Кнопка ниже намеренно неактивна: мы не публикуем бинарник без отдельного разрешения.'
                  : 'The build exists locally in the project repository and is not hosted anywhere. The button below is intentionally inactive: the binary is not published without explicit permission.'}
              </p>
              <div className="cta-actions">
                <span className="button secondary" aria-disabled="true" role="link">
                  {ru ? 'Ссылка не опубликована' : 'No public link'}
                </span>
                <a className="button secondary" href="#verify">
                  {t(locale, 'downloads.verifyTitle')}
                </a>
              </div>
            </div>
            <dl className="build-side">
              <div><dt>{ru ? 'Платформа' : 'Platform'}</dt><dd>Windows 10/11 · x64</dd></div>
              <div><dt>{ru ? 'Движок' : 'Engine'}</dt><dd>Godot 4.7.2 stable</dd></div>
              <div><dt>{ru ? 'Файл' : 'File'}</dt><dd>{buildInfo?.filename ?? 'NEBULA-windows.zip'}</dd></div>
              <div><dt>{t(locale, 'downloads.size')}</dt><dd>{buildInfo ? formatBytes(buildInfo.sizeBytes) : '—'}</dd></div>
              <div><dt>{ru ? 'Собрано' : 'Built'}</dt><dd>{buildInfo?.builtAt ?? '—'}</dd></div>
            </dl>
          </div>
        </div>

        <Section title={t(locale, 'downloads.requirementsTitle')}>
          <div className="requirements">
            <div className="req-block">
              <h3>{ru ? 'Минимум' : 'Minimum'}</h3>
              <ul>
                <li>Windows 10 64-bit (21H2+)</li>
                <li>4 GB RAM</li>
                <li>GPU с OpenGL 3.3 / DirectX 11</li>
                <li>300 MB свободного места</li>
                <li>Клавиатура; геймпад рекомендуется</li>
              </ul>
            </div>
            <div className="req-block">
              <h3>{ru ? 'Рекомендуется' : 'Recommended'}</h3>
              <ul>
                <li>Windows 11 64-bit</li>
                <li>8 GB RAM</li>
                <li>Разрешение 1920×1080</li>
                <li>Наушники (эмбиент и звуковые подсказки)</li>
                <li>Геймпад с двумя стиками</li>
              </ul>
            </div>
          </div>
        </Section>

        <Section title={t(locale, 'downloads.installTitle')}>
          <div className="prose">
            <ol>
              <li>{ru ? 'Распакуйте архив в отдельную папку; установщик не нужен.' : 'Extract the archive into its own folder; there is no installer.'}</li>
              <li>{ru ? 'Запустите NEBULA.exe. Консольная версия нужна только для отладки.' : 'Run NEBULA.exe. The console build is only for debugging.'}</li>
              <li>{ru ? 'Сохранения и настройки хранятся в %APPDATA%\\Godot\\app_userdata\\NEBULA.' : 'Saves and settings live in %APPDATA%\\Godot\\app_userdata\\NEBULA.'}</li>
              <li>{ru ? 'Удаление папки игры не удаляет сохранения; удалите их вручную, если нужно.' : 'Deleting the game folder does not delete saves; remove them manually if needed.'}</li>
            </ol>
          </div>
        </Section>

        <Section id="verify" title={t(locale, 'downloads.verifyTitle')}>
          <div className="prose">
            <p>
              {ru
                ? 'Если архив получен из локальной сборки, сверьте SHA-256 перед запуском:'
                : 'If the archive came from a local build, compare its SHA-256 before running it:'}
            </p>
            <pre className="code-block"><code>Get-FileHash .\NEBULA-windows.zip -Algorithm SHA256</code></pre>
            <p>{ru ? 'Ожидаемое значение для текущей сборки:' : 'Expected value for the current build:'}</p>
            <pre className="code-block"><code>{buildInfo?.sha256 ?? (ru ? 'сборка ещё не зафиксирована' : 'build not recorded yet')}</code></pre>
          </div>
        </Section>

        <Section title={ru ? 'Известные ограничения' : 'Known limitations'}>
          <div className="prose">
            <ul>
              <li>{ru ? 'Только Windows x64. Linux и macOS не собирались.' : 'Windows x64 only. Linux and macOS were not built.'}</li>
              <li>{ru ? 'Нет озвучки: весь текст читается.' : 'No voice acting: all dialogue is text.'}</li>
              <li>{ru ? 'Графика стилизованная, процедурная; это не финальный продакшн-арт.' : 'The art is stylised and procedural; it is not final production art.'}</li>
              <li>{ru ? 'Автосохранение пишется при входах в главу, решении загадок и подборе артефактов.' : 'Autosave fires on chapter entry, puzzle completion and artifact pickup.'}</li>
            </ul>
          </div>
        </Section>
      </div>
    </>
  );
}
