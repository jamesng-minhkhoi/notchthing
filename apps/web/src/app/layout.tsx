import type { Metadata, Viewport } from "next";
import { Inter } from "next/font/google";
import { Analytics } from "@vercel/analytics/next";
import { NotchProvider } from "@/components/NotchContext";
import { Header } from "@/components/Header";
import { Footer } from "@/components/Footer";
import { BootCover } from "@/components/BootCover";
import { RouteProgress } from "@/components/RouteProgress";
import { SmoothScroll } from "@/components/SmoothScroll";
import "./globals.css";
import "./motion.css";

const inter = Inter({
  subsets: ["latin"],
  variable: "--font-inter",
  display: "swap",
});

const siteUrl =
  process.env.NEXT_PUBLIC_SITE_URL ??
  (process.env.VERCEL_URL ? `https://${process.env.VERCEL_URL}` : "http://localhost:3000");

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  viewportFit: "cover",
  themeColor: "#10120F",
};

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title: {
    default: "NotchThing: Turn your Mac's notch into anything.",
    template: "%s · NotchThing",
  },
  description:
    "A modular, Apple-notarized macOS notch host. Start with Music Stash, Focus Timer, Pocket, Habit Tracker, or AI Agent MCP status, or build your own plugin in TypeScript.",
  openGraph: {
    title: "NotchThing: Turn your Mac's notch into anything.",
    description:
      "Modular macOS notch host with a TypeScript Plugin SDK, open registry, and Local MCP bridge. Signed and Apple-notarized for macOS 14.2+.",
    type: "website",
    siteName: "NotchThing",
  },
  twitter: {
    card: "summary_large_image",
    title: "NotchThing: Turn your Mac's notch into anything.",
    description:
      "Turn your Mac's notch into Music, Focus Timer, Pocket, Habits, or AI Agent status with open TypeScript plugins.",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={inter.variable} suppressHydrationWarning>
      <body className="min-h-screen selection:bg-[var(--ink)] selection:text-[var(--paper)]">
        <BootCover />
        <NotchProvider>
          <Header />
          <main>{children}</main>
          <Footer />
        </NotchProvider>
        <RouteProgress />
        <SmoothScroll />
        <Analytics />
      </body>
    </html>
  );
}
