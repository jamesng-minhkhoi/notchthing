"use client";

import type { ReactNode } from "react";
import { usePathname } from "next/navigation";

export default function Template({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  // Docs pages share one key: their layout keeps the sidebar and fades only the article.
  return <div key={pathname.startsWith("/docs") ? "/docs" : pathname} className="route-fade">{children}</div>;
}
