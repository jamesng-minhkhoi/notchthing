import type { ReactNode } from "react";
import { DocsShell } from "@/components/docs/DocsShell";

/** One shell for every docs page, so the sidebar stays put and only the article changes. */
export default function DocsLayout({ children }: { children: ReactNode }) {
  return <DocsShell>{children}</DocsShell>;
}
