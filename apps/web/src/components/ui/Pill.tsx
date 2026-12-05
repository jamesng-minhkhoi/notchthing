import type { ButtonHTMLAttributes, ReactNode } from "react";
import Link from "next/link";

type Variant = "primary" | "soft";

const styles: Record<Variant, string> = {
  primary: "bg-[var(--pill)] text-[var(--paper)] hover:opacity-90",
  soft: "bg-white/[.08] text-[var(--ink)] hover:bg-white/[.13]",
};

const base = "m1-press inline-flex min-h-10 items-center justify-center gap-2 whitespace-nowrap rounded-full px-[18px] text-sm font-medium no-underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]";

export function Pill({
  children,
  variant = "primary",
  href,
  className = "",
  ...buttonProps
}: {
  children: ReactNode;
  variant?: Variant;
  href?: string;
  className?: string;
} & Omit<ButtonHTMLAttributes<HTMLButtonElement>, "className">) {
  const classNames = `${base} ${styles[variant]} ${className}`;
  if (href) {
    return <Link href={href} className={classNames}>{children}</Link>;
  }
  return <button {...buttonProps} type={buttonProps.type ?? "button"} className={classNames}>{children}</button>;
}
