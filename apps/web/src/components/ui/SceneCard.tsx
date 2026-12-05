import type { CSSProperties, ReactNode } from "react";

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
  const style: CSSProperties = {
    backgroundImage: `url("${src}")`,
    backgroundPosition: position,
  };
  return (
    <section
      className={`relative flex flex-col items-center justify-center overflow-hidden rounded-2xl bg-cover bg-no-repeat ${className}`}
      style={style}
    >
      {children}
    </section>
  );
}
