import type { MetadataRoute } from "next";

import { STYLES_ON_SALE } from "@/lib/constants";

const SITE_URL = process.env.NEXT_PUBLIC_SITE_URL ?? "https://notchthing.vercel.app";

export default function sitemap(): MetadataRoute.Sitemap {
  const routes = [
    "",
    "/download",
    "/plugins",
    "/docs",
    "/docs/quickstart",
    "/docs/manifest",
    "/docs/sdk",
    "/docs/testing",
    "/docs/permissions",
    "/docs/mcp",
    "/docs/publish",
    "/changelog",
    "/privacy",
    ...(STYLES_ON_SALE ? ["/terms"] : []),
    "/llms.txt",
    "/llms-full.txt",
    "/docs.md",
  ];
  return routes.map((route) => ({
    url: `${SITE_URL}${route}`,
    changeFrequency: route === "" || route === "/download" ? "weekly" : "monthly",
    priority: route === "" || route === "/docs" ? 1 : 0.8,
  }));
}
