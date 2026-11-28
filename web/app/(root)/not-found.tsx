import Link from 'next/link';

export default function NotFound() {
  return (
    <div className="centered">
      <h1>Signal lost</h1>
      <p>This page is not in the archive. A memory section may be damaged.</p>
      <p>
        <Link href="/ru/" className="button">
          На главную
        </Link>
      </p>
    </div>
  );
}
