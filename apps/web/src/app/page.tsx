import { HeroSection } from "@/components/HeroSection";
import { StepperSection } from "@/components/StepperSection";
import {
  FaqAndClosingSection,
  FeaturesSplitSection,
} from "@/components/LandingSections";

export default function HomePage() {
  return (
    <>
      <HeroSection />
      <StepperSection />
      <FeaturesSplitSection />
      <FaqAndClosingSection />
    </>
  );
}
