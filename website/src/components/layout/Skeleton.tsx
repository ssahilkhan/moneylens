export function SkeletonCard() {
  return (
    <div className="glass p-6 animate-pulse">
      <div className="w-10 h-10 rounded-xl bg-card-light mb-4" />
      <div className="h-4 bg-card-light rounded w-3/4 mb-3" />
      <div className="h-3 bg-card-light rounded w-full mb-2" />
      <div className="h-3 bg-card-light rounded w-5/6" />
    </div>
  );
}

export function SkeletonText({ className = "" }: { className?: string }) {
  return (
    <div className={`h-3 bg-card-light rounded animate-pulse ${className}`} />
  );
}

export function SkeletonHero() {
  return (
    <div className="min-h-[80vh] flex items-center animate-pulse">
      <div className="max-w-3xl mx-auto px-4 w-full">
        <div className="h-4 bg-card-light rounded-full w-48 mb-8 mx-auto" />
        <div className="h-12 bg-card-light rounded w-3/4 mb-4 mx-auto" />
        <div className="h-12 bg-card-light rounded w-1/2 mb-6 mx-auto" />
        <div className="h-4 bg-card-light rounded w-full mb-2 mx-auto" />
        <div className="h-4 bg-card-light rounded w-5/6 mb-8 mx-auto" />
        <div className="flex gap-4 justify-center">
          <div className="h-12 bg-card-light rounded-full w-36" />
          <div className="h-12 bg-card-light rounded-full w-36" />
        </div>
      </div>
    </div>
  );
}
