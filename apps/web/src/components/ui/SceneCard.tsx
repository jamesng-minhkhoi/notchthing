"use client";

import { useEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";

// Average colour of each scene photo: the card's placeholder while the photo loads (R8Skeleton C).
const TONES: Record<string, string> = {
  "/scenes/dusk.jpg": "#464794",
  "/scenes/violet.jpg": "#4C3680",
  "/scenes/ember.jpg": "#622E28",
  "/scenes/tide.jpg": "#33585A",
};

type State = "loading" | "loaded" | "failed";

/** Photos already revealed in this page session: client navigation back shows them at once. */
const seen = new Set<string>();

/**
 * Scene card with a lazy photo: its average tone with a faint 1.8s sweep while loading, then the
 * photo fades in and sharpens from 24px blur (blur-up, 900ms). A failed photo leaves the tone.
 * A photo already revealed in this page session shows at once, with no animation.
 */
export function SceneCard({
  src,
  children,
  className = "",
  position = "center",
}: {
  src: string;
  children: ReactNode;
  className?: string;
  position?: string;
}) {
  const image = useRef<HTMLImageElement>(null);
  // Empty on the server and at hydration, so first render always matches.
  const [instant] = useState(() => seen.has(src));
  const [state, setState] = useState<State>(instant ? "loaded" : "loading");

  // onLoad can fire before hydration; read the element once mounted. A first visit still reveals.
  useEffect(() => {
    const node = image.current;
    if (!node?.complete || instant) return;
    setState(node.naturalWidth > 0 ? "loaded" : "failed");
  }, [instant]);
  useEffect(() => { if (state === "loaded") seen.add(src); }, [state, src]);

  return (
    <section
      className={`scene-card relative flex flex-col items-center justify-center overflow-hidden rounded-2xl ${className}`}
      style={{ "--scene-tone": TONES[src] ?? "var(--raised)" } as CSSProperties}
    >
      <span aria-hidden="true" className="scene-media" data-state={state} data-instant={instant || undefined}>
        {/* eslint-disable-next-line @next/next/no-img-element -- needs a real load event for the reveal */}
        <img ref={image} src={src} alt="" loading="lazy" decoding="async" onLoad={() => setState("loaded")} onError={() => setState("failed")} className="scene-img" style={{ objectPosition: position }} />
      </span>
      {children}
    </section>
  );
}
