import type { Metadata, Viewport } from "next";
import { Inter } from "next/font/google";
import { Analytics } from "@vercel/analytics/next";
import { NotchProvider } from "@/components/NotchContext";
import { MacOSHeaderNotch } from "@/components/MacOSHeaderNotch";
import { Footer } from "@/components/Footer";
import "./globals.css";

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
  themeColor: "#f5f5f5",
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
    <html lang="en" className={inter.variable}>
      <body className="min-h-screen font-sans antialiased selection:bg-[#111114] selection:text-white">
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
