'use client';

import { useEffect } from 'react';

export default function RootPage() {
  useEffect(() => {
    const preferred = navigator.language.toLowerCase().startsWith('ru') ? 'ru' : 'en';
    window.location.replace(`/${preferred}/`);
  }, []);
  return (
    <div className="boot">
      <p>NEBULA</p>
      <p>
        <a href="/ru/">RU</a> · <a href="/en/">EN</a>
      </p>
    </div>
  );
}
