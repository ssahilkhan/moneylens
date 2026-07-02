import Link from "next/link";

export default function NotFound() {
  return (
    <div className="flex items-center justify-center min-h-[80vh]">
      <div className="text-center">
        <div className="text-6xl font-bold text-gradient mb-4">404</div>
        <h1 className="text-2xl font-bold mb-2">Page not found</h1>
        <p className="text-text-secondary mb-8">
          The page you&apos;re looking for doesn&apos;t exist.
        </p>
        <Link
          href="/"
          className="inline-flex items-center px-6 py-3 rounded-full bg-electric-blue text-white font-medium hover:bg-electric-blue/90 transition-all"
        >
          Go Home
        </Link>
      </div>
    </div>
  );
}
