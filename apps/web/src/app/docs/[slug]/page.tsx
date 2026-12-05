import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { DocsArticle } from "@/components/docs/DocsArticle";
import { DocsShell } from "@/components/docs/DocsShell";

const articles = [
  { slug: "quickstart", title: "Quickstart" },
  { slug: "manifest", title: "manifest.json" },
  { slug: "testing", title: "Simulator & testing" },
  { slug: "permissions", title: "Sandbox & permissions" },
  { slug: "mcp", title: "Local MCP" },
  { slug: "publish", title: "Publish" },
] as const;

export function generateStaticParams() {
  return articles.map(({ slug }) => ({ slug }));
}

export async function generateMetadata({ params }: { params: Promise<{ slug: string }> }): Promise<Metadata> {
  const { slug } = await params;
  const article = articles.find((item) => item.slug === slug);
  return article ? { title: article.title, description: `NotchThing plugin developer documentation: ${article.title}.` } : {};
}

export default async function DocsArticlePage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const article = articles.find((item) => item.slug === slug);
  if (!article) notFound();
  return <DocsShell title={article.title}><DocsArticle slug={slug} /></DocsShell>;
}
