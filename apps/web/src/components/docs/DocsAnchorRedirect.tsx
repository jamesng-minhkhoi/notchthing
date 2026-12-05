"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";

const anchorRoutes: Record<string, string> = {
  quickstart: "/docs/quickstart",
  manifest: "/docs/manifest",
  primitives: "/docs/sdk",
  "simulator-testing": "/docs/testing",
  permissions: "/docs/permissions",
  "local-mcp": "/docs/mcp",
  publish: "/docs/publish",
};

export function DocsAnchorRedirect() {
  const router = useRouter();
  useEffect(() => {
    const anchor = window.location.hash.slice(1);
    const destination = anchorRoutes[anchor];
    if (destination) router.replace(destination);
  }, [router]);
  return null;
}
