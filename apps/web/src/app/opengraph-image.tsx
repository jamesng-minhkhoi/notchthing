import { ImageResponse } from "next/og";
import { getLatestRelease } from "@/lib/release";

export const revalidate = 300;
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default async function OpenGraphImage() {
  const { version } = await getLatestRelease();
  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          background: "#FBFBFD",
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "space-between",
          padding: "0 72px 64px",
          fontFamily: "-apple-system, BlinkMacSystemFont, sans-serif",
        }}
      >
        {/* Top Black Concave-Style Notch Bar */}
        <div
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            width: 440,
            height: 62,
            background: "#050507",
            borderBottomLeftRadius: 24,
            borderBottomRightRadius: 24,
            padding: "0 24px",
            boxShadow: "0 18px 40px rgba(0,0,0,0.22)",
          }}
        >
          <div
            style={{
              width: 28,
              height: 28,
              borderRadius: 7,
              background: "linear-gradient(135deg, #2b5876, #1b2838)",
            }}
          />
          <div style={{ color: "#EDEDEF", fontSize: 18, fontWeight: 600 }}>NotchThing</div>
          <div style={{ display: "flex", alignItems: "center", gap: 4 }}>
            <div style={{ width: 4, height: 12, borderRadius: 2, background: "#30D158" }} />
            <div style={{ width: 4, height: 22, borderRadius: 2, background: "#30D158" }} />
            <div style={{ width: 4, height: 14, borderRadius: 2, background: "#30D158" }} />
            <div style={{ width: 4, height: 18, borderRadius: 2, background: "#30D158" }} />
          </div>
        </div>

        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", textAlign: "center" }}>
          <div
            style={{
              fontSize: 64,
              fontWeight: 700,
              color: "#111114",
              letterSpacing: "-0.035em",
              lineHeight: 1.08,
            }}
          >
            Your Mac&apos;s notch,
          </div>
          <div
            style={{
              fontSize: 64,
              fontWeight: 700,
              color: "#111114",
              letterSpacing: "-0.035em",
              lineHeight: 1.08,
            }}
          >
            actually useful.
          </div>
          <div
            style={{
              marginTop: 22,
              fontSize: 24,
              color: "#63636A",
            }}
          >
            Music, AI agents, focus timer, and file shelf in your MacBook notch.
          </div>
        </div>

        <div
          style={{
            display: "flex",
            alignItems: "center",
            gap: 12,
            background: "#111114",
            color: "#FFFFFF",
            borderRadius: 999,
            padding: "14px 28px",
            fontSize: 20,
            fontWeight: 600,
          }}
        >
          v{version} · macOS 14.2+ Apple Silicon
        </div>
      </div>
    ),
    { ...size }
  );
}
