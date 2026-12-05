"use client";

import { useEffect, useRef, useState, type ReactNode } from "react";

// 32px copy of /scenes/dusk.jpg, shown blurred until the full image arrives.
const DUSK_PLACEHOLDER = "data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAA4KCw0LCQ4NDA0QDw4RFiQXFhQUFiwgIRokNC43NjMuMjI6QVNGOj1OPjIySGJJTlZYXV5dOEVmbWVabFNbXVn/2wBDAQ8QEBYTFioXFypZOzI7WVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVlZWVn/wAARCAASACADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDCSxR/ulTSNZxqcFlB+tTYh7Rn/P4007B0jH516ntL7Ij2dtyMWcZOA6Z+tO+wL6r+dN3hTkIM/UUhkOchFz+FPm8ieVdx4prMfU0UVoge5GSc9TRk+pooqQP/2Q==";

/** True after the hero has arrived once in this page session, so client navigation back is instant. */
let arrived = false;

/** Hero arrival (MotionS): a 24px-blurred tiny copy sharpens when the real image loads. Once per visit. */
export function HeroBackdrop({ src, position }: { src: string; position: string }) {
  const image = useRef<HTMLImageElement>(null);
  const [instant] = useState(() => arrived);
  const [loaded, setLoaded] = useState(instant);

  useEffect(() => {
    if (image.current?.complete) setLoaded(true);
    return () => { arrived = true; };
  }, []);

  return (
    <span aria-hidden="true" className="absolute inset-0 overflow-hidden">
      <span className="absolute inset-0 scale-[1.06] bg-cover blur-[24px]" style={{ backgroundImage: `url("${DUSK_PLACEHOLDER}")`, backgroundPosition: position }} />
      {/* eslint-disable-next-line @next/next/no-img-element -- needs a real load event for the blur-up */}
      <img ref={image} src={src} alt="" decoding="async" onLoad={() => setLoaded(true)} data-loaded={loaded} data-instant={instant} className="hero-img absolute inset-0 h-full w-full object-cover" style={{ objectPosition: position }} />
    </span>
  );
}

/** Headline lines rise (520ms, second line +40ms) on the first arrival only. */
export function HeroHeadline({ className, first, second }: { className: string; first: ReactNode; second: ReactNode }) {
  const [rise] = useState(() => !arrived);
  return (
    <h1 className={`${className} ${rise ? "hero-rise" : ""}`}>
      {first}
      <span className={`text-white/[.66] ${rise ? "hero-rise hero-rise-2 inline-block" : ""}`}>{second}</span>
    </h1>
  );
}
