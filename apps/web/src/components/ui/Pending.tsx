/** Bounded pending state: 13px ring spinner plus a label (shimmering, or at 60% ink). */
export function Pending({ label, shimmer = false }: { label: string; shimmer?: boolean }) {
  return (
    <>
      <span aria-hidden="true" className="m1-spinner" />
      <span className={shimmer ? "m1-shimmer" : "opacity-60"}>{label}</span>
    </>
  );
}

/** The board's success check (MotionS: download "Check your Downloads", copy "Copied"). */
export function CheckGlyph({ size = 14, className = "" }: { size?: number; className?: string }) {
  return (
    <svg aria-hidden="true" width={size} height={size} viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={`shrink-0 ${className}`}>
      <path d="M3.5 8.5l3 3 6-7" />
    </svg>
  );
}
