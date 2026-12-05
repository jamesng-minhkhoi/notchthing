/**
 * First-load loader on the hero screen (board "Logo 2 loader, then C as the notch entrance"). Static
 * markup, visible only while BootCover's script holds data-boot on <html>: a dark screen with the app
 * icon, its face windows blank (/boot/logo-off.webp) and redrawn here so they can move. The logo wakes
 * up, looks around, lights up, looks up and jumps into the notch (motion.css, "First load, home").
 */
const CREAM = "#FAE6CA";
const glow = { filter: "drop-shadow(0 0 7px rgba(250,230,202,.55))" };

export function HeroBoot() {
  return (
    <div className="hero-boot" aria-hidden="true">
      <div className="boot-logo">
        {/* eslint-disable-next-line @next/next/no-img-element -- must paint before hydration */}
        <img src="/boot/logo-off.webp" alt="" width={400} height={400} fetchPriority="high" decoding="async" />
        <svg viewBox="0 0 512 512" fill={CREAM}>
          <g className="boot-look" style={glow}>
            <circle className="boot-eye" cx="181" cy="152" r="14" />
            <circle className="boot-eye" cx="236" cy="155" r="14" />
          </g>
          <g className="boot-face" style={glow}>
            <g className="boot-bars">
              <rect x="147" y="276" width="15" height="26" rx="7.5" />
              <rect x="172" y="259" width="15" height="43" rx="7.5" />
              <rect x="198" y="272" width="15" height="31" rx="7.5" />
            </g>
            <circle className="boot-spin" cx="398" cy="281.5" r="22" fill="none" stroke={CREAM} strokeWidth="9" strokeLinecap="round" pathLength={100} strokeDasharray="78 100" />
            <circle className="boot-dot" cx="205" cy="406" r="15" />
          </g>
        </svg>
      </div>
    </div>
  );
}
