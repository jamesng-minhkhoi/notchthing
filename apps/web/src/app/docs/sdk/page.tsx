import type { Metadata } from "next";
import { DocsShell } from "@/components/docs/DocsShell";
import { DocsSDK } from "@/components/docs/DocsSDK";
import { LATEST_VERSION } from "@/lib/constants";

export const metadata: Metadata = {
  title: "SDK Primitives",
  description: `Complete @notchthing/sdk v2.1 and Host v${LATEST_VERSION} primitive reference.`,
};

export default function DocsSdkPage() {
  return <DocsShell title="SDK primitives" wide><DocsSDK /></DocsShell>;
}
