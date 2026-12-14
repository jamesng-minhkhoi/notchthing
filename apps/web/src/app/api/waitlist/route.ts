import { NextResponse } from "next/server";

export const dynamic = "force-dynamic";

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

type Body = { email?: unknown; company?: unknown };

/**
 * Windows waitlist: adds the address to the Buttondown list (`BUTTONDOWN_API_KEY`), which sends its
 * own confirmation email (double opt-in). A duplicate address answers like a new one, so the form
 * never reveals who is already on the list.
 */
export async function POST(request: Request) {
  let body: Body;
  try {
    body = (await request.json()) as Body;
  } catch {
    return NextResponse.json({ ok: false, reason: "invalid" }, { status: 400 });
  }
  // Honeypot: a hidden field people never fill. Answer as if it worked so bots learn nothing.
  if (typeof body.company === "string" && body.company.trim() !== "") return NextResponse.json({ ok: true });

  const email = typeof body.email === "string" ? body.email.trim() : "";
  if (email.length > 254 || !EMAIL.test(email)) return NextResponse.json({ ok: false, reason: "invalid" }, { status: 400 });

  const key = process.env.BUTTONDOWN_API_KEY;
  if (!key) return NextResponse.json({ ok: false, reason: "unavailable" }, { status: 503 });

  const ip = request.headers.get("x-forwarded-for")?.split(",")[0]?.trim();
  try {
    const res = await fetch("https://api.buttondown.com/v1/subscribers", {
      method: "POST",
      headers: { Authorization: `Token ${key}`, "Content-Type": "application/json" },
      body: JSON.stringify(ip ? { email_address: email, ip_address: ip } : { email_address: email }),
      cache: "no-store",
    });
    if (res.status === 201) return NextResponse.json({ ok: true });
    const detail = (await res.text()).toLowerCase();
    if (res.status === 400 && /already|exists|duplicate/.test(detail)) return NextResponse.json({ ok: true });
    if (res.status === 400 && /email/.test(detail) && /invalid|valid/.test(detail)) {
      return NextResponse.json({ ok: false, reason: "invalid" }, { status: 400 });
    }
    console.error("waitlist: buttondown", res.status, detail.slice(0, 200));
  } catch (error) {
    console.error("waitlist: buttondown unreachable", error);
  }
  return NextResponse.json({ ok: false, reason: "unavailable" }, { status: 502 });
}
