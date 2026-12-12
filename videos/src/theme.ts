import {loadFont} from "@remotion/google-fonts/PlusJakartaSans";

const {fontFamily} = loadFont("normal", {
  weights: ["500", "600", "700", "800"],
  subsets: ["latin"],
});

export {fontFamily};

export const WIDTH = 1080;
export const HEIGHT = 1920;

/** Paleta Dark Glass & Ouro alinhada ao Design System do Carteira Educada. */
export const ink = "#0D1319";
export const inkElevated = "#151E28";
export const inkSubtle = "#1D2834";
export const obsidianBorder = "rgba(247, 187, 50, 0.24)";

export const gold = "#F7BB32";
export const goldBright = "#FFBA1C";
export const goldSoft = "rgba(247, 187, 50, 0.14)";

export const positive = "#34D399";
export const positiveSoft = "rgba(52, 211, 153, 0.15)";
export const negative = "#F87171";
export const negativeSoft = "rgba(248, 113, 113, 0.15)";

export const textPrimary = "#F4F6F8";
export const textSecondary = "#9BA8B6";
export const textMuted = "#6B7987";

export const tabular = {
  fontVariantNumeric: "tabular-nums" as const,
};

export const cardStyle = {
  background:
    "linear-gradient(160deg, rgba(29, 40, 52, 0.9) 0%, rgba(15, 22, 30, 0.94) 100%)",
  border: `1.5px solid ${obsidianBorder}`,
  borderRadius: 28,
  boxShadow:
    "0 28px 64px rgba(0, 0, 0, 0.55), inset 0 1px 0 rgba(255, 255, 255, 0.06)",
};
