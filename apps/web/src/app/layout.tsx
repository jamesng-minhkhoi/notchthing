import type { Metadata } from "next";
import { Analytics } from "@vercel/analytics/next";
import { NotchProvider } from "@/components/NotchContext";
import { MacOSHeaderNotch } from "@/components/MacOSHeaderNotch";
import { Footer } from "@/components/Footer";
import "./globals.css";

const siteUrl =
  process.env.NEXT_PUBLIC_SITE_URL ??
  (process.env.VERCEL_URL ? `https://${process.env.VERCEL_URL}` : "http://localhost:3000");

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title: {
    default: "NotchThing — Drop any music into your Mac's notch.",
    template: "%s · NotchThing",
  },
  description:
    "Drag a YouTube, Spotify, or SoundCloud link — or drop any audio file — straight into your MacBook notch. Stash it locally, organize it fast, and play it back without breaking flow.",
  openGraph: {
    title: "NotchThing — Drop any music into your Mac's notch.",
    description:
      "A calm, native macOS music stash and player that lives in your MacBook's notch. Free during Beta for macOS 14.2+ Apple Silicon.",
    type: "website",
    siteName: "NotchThing",
  },
  twitter: {
    card: "summary_large_image",
    title: "NotchThing — Drop any music into your Mac's notch.",
    description:
      "A calm, native macOS music stash and player that lives in your MacBook's notch.",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="min-h-screen antialiased selection:bg-[#111114] selection:text-white">
        <NotchProvider>
          <MacOSHeaderNotch />
          <main>{children}</main>
          <Footer />
        </NotchProvider>
        <Analytics />
      </body>
    </html>
  );
}
