import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { GITHUB_ISSUES_URL, STYLES_ON_SALE } from "@/lib/constants";

export const metadata: Metadata = {
  title: "Terms and refunds",
  description: "What you get when you buy NotchThing Styles, and how to get your money back.",
};

const sections = [
  { title: "What you’re buying", text: "A license for NotchThing Styles: the ready-made styles, the style editor, and styles added later. $9 once, taxes may be added at checkout. It is not a subscription." },
  { title: "Where you can use it", text: "On up to 3 Macs that you use. To move it, choose Remove from this Mac in Settings on the old one. Please don’t share or resell your key." },
  { title: "Refunds", text: "Within 14 days of buying, for any reason. Reply to your Polar receipt email. After a refund the key stops working and your notch goes back to Standard. Styles you made stay on your Mac." },
  { title: "Who takes the payment", text: "Polar sells the license on our behalf. It handles the payment, tax and receipt, and we never see your card details." },
  { title: "If something goes away", text: "Styles keeps working offline on Macs where it is already unlocked, even if the license service is down. The rest of the app is free and doesn’t depend on a license." },
];

export default function TermsPage() {
  if (!STYLES_ON_SALE) notFound();
  return <main className="mx-auto max-w-[820px] px-4 pb-[92px] pt-16 sm:px-6">
    <h1 className="mb-5 text-[28px] font-normal leading-[1.2] tracking-[-.015em] text-[var(--ink)] sm:text-[32px]">Terms and refunds</h1>
    <p className="mb-7 text-[15px] leading-[1.65] text-[var(--body)]"><span className="text-[var(--ink)]">These cover NotchThing Styles, the one thing we sell.</span> The app itself is free and open source under AGPL-3.0.</p>
    {sections.map((section) => (
      <section key={section.title} className="mt-9">
        <h2 className="mb-2 text-[19px] font-normal text-[var(--ink)]">{section.title}</h2>
        <p className="m-0 text-[15px] leading-[1.65] text-[var(--body)]">{section.text}</p>
      </section>
    ))}
    <p className="mt-9 text-[15px] leading-[1.65] text-[var(--body)]">Questions about the app? <a href={GITHUB_ISSUES_URL} className="text-[var(--ink)] underline underline-offset-4">Ask on GitHub</a>. Keep your license key out of public posts.</p>
  </main>;
}
