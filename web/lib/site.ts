const configured = process.env.NEXT_PUBLIC_SITE_URL?.trim();

export const siteUrl = configured ? configured.replace(/\/+$/, '') : null;

export function absoluteUrl(pathname: string): string {
  const path = pathname.startsWith('/') ? pathname : `/${pathname}`;
  return siteUrl ? `${siteUrl}${path}` : path;
}

export function isSiteUrlConfigured(): boolean {
  return siteUrl !== null;
}
