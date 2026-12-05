import { NextResponse } from "next/server";
import { buildLlmsFullMarkdown } from "@/lib/docs-output";

export const dynamic = "force-static";

export function GET() {
  return new NextResponse(buildLlmsFullMarkdown(), {
    headers: {
      "Content-Type": "text/markdown; charset=utf-8",
      "Cache-Control": "public, max-age=3600",
    },
  });
}
