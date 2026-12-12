import {AbsoluteFill, Img, staticFile, useCurrentFrame, useVideoConfig} from "remotion";
import {BOUNCY, SMOOTH, springAt} from "../lib/motion";
import {cardStyle, fontFamily, gold, goldSoft, obsidianBorder, textPrimary, textSecondary} from "../theme";

type Props = {
  headline: string;
  highlight: string;
  cta?: string;
};

/** Cena de encerramento com identidade do app e chamada para seguir @carteiraeducada. */
export const AppCtaScene: React.FC<Props> = ({
  headline,
  highlight,
  cta = "Siga @carteiraeducada",
}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();

  const logoIn = springAt(frame, fps, 2, BOUNCY);
  const textIn = springAt(frame, fps, 12, SMOOTH);
  const badgeIn = springAt(frame, fps, 22, SMOOTH);

  return (
    <AbsoluteFill
      style={{
        alignItems: "center",
        justifyContent: "center",
        padding: "0 76px",
        fontFamily,
      }}
    >
      <div
        style={{
          ...cardStyle,
          width: "100%",
          padding: "56px 44px",
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          textAlign: "center",
          gap: 28,
          transform: `scale(${0.92 + logoIn * 0.08})`,
          opacity: logoIn,
        }}
      >
        <Img
          src={staticFile("logo.png")}
          style={{
            width: 140,
            height: 140,
            borderRadius: 32,
            border: `2.5px solid ${gold}`,
            boxShadow: "0 18px 44px rgba(247, 187, 50, 0.25)",
          }}
        />
        <div
          style={{
            fontSize: 48,
            fontWeight: 800,
            lineHeight: 1.12,
            letterSpacing: -1.1,
            color: textPrimary,
            opacity: textIn,
            transform: `translateY(${(1 - textIn) * 20}px)`,
          }}
        >
          {headline} <span style={{color: gold}}>{highlight}</span>
        </div>
        <div
          style={{
            padding: "16px 34px",
            borderRadius: 999,
            background: goldSoft,
            border: `1.5px solid ${obsidianBorder}`,
            fontSize: 30,
            fontWeight: 800,
            color: gold,
            opacity: badgeIn,
            transform: `scale(${0.94 + badgeIn * 0.06})`,
          }}
        >
          {cta}
        </div>
        <div
          style={{
            fontSize: 24,
            fontWeight: 600,
            color: textSecondary,
            opacity: badgeIn,
          }}
        >
          Organize seu mês sem planilhas complicadas
        </div>
      </div>
    </AbsoluteFill>
  );
};
