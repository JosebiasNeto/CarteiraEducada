import {AbsoluteFill, Img, staticFile} from "remotion";
import {
  fontFamily,
  gold,
  goldSoft,
  ink,
  inkElevated,
  inkSubtle,
  obsidianBorder,
  textPrimary,
  textSecondary,
} from "../theme";

export type ReelCoverProps = {
  /** Rótulo curto de categoria (ex.: "CONTROLE DE CARTÃO"). */
  kicker: string;
  /** Manchete principal da capa (2 a 3 linhas curtas). */
  title: React.ReactNode;
  titleSize?: number;
  /** Linha de contexto abaixo da manchete. */
  subtitle?: string;
  /** Cor de destaque das bordas e barra inferior. */
  accentColor?: string;
  /** Ilustração SVG dentro de palco 920x400 (`viewBox="0 0 920 400"`). */
  art: React.ReactNode;
};

/**
 * Capa padrão 1080x1920 para Reels com zona segura para grade 3:4 e recorte 1:1.
 */
export const ReelCover: React.FC<ReelCoverProps> = ({
  kicker,
  title,
  titleSize = 78,
  subtitle,
  accentColor = gold,
  art,
}) => (
  <AbsoluteFill
    style={{
      background: `linear-gradient(170deg, ${ink} 0%, ${inkElevated} 48%, #090D12 100%)`,
      fontFamily,
      overflow: "hidden",
    }}
  >
    <div
      style={{
        position: "absolute",
        left: 200,
        top: 190,
        width: 680,
        height: 680,
        borderRadius: "50%",
        background: `radial-gradient(circle, ${gold} 0%, transparent 66%)`,
        opacity: 0.14,
      }}
    />

    <AbsoluteFill
      style={{
        backgroundImage: "radial-gradient(rgba(247, 187, 50, 0.15) 1.5px, transparent 1.5px)",
        backgroundSize: "42px 42px",
        maskImage: "radial-gradient(ellipse 74% 58% at 50% 48%, black 0%, transparent 76%)",
      }}
    />

    {/* Moldura segura para grade 3:4 (y 265..1655) */}
    <div
      style={{
        position: "absolute",
        left: 48,
        right: 48,
        top: 265,
        bottom: 265,
        borderRadius: 36,
        border: `2px solid ${obsidianBorder}`,
        boxShadow: "inset 0 0 0 1px rgba(255, 255, 255, 0.04)",
      }}
    >
      <div
        style={{
          position: "absolute",
          top: -2,
          left: 44,
          width: 130,
          height: 5,
          borderRadius: 4,
          background: accentColor,
        }}
      />
      <div
        style={{
          position: "absolute",
          bottom: -2,
          right: 44,
          width: 130,
          height: 5,
          borderRadius: 4,
          background: gold,
        }}
      />
    </div>

    {/* Kicker */}
    <div
      style={{
        position: "absolute",
        left: 80,
        right: 80,
        top: 326,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        gap: 20,
      }}
    >
      <div
        style={{
          flex: 1,
          height: 2,
          background: "linear-gradient(90deg, transparent, rgba(247, 187, 50, 0.5))",
        }}
      />
      <div
        style={{
          padding: "10px 28px",
          borderRadius: 999,
          background: inkSubtle,
          border: `2px solid ${accentColor}`,
          color: accentColor,
          fontSize: 25,
          fontWeight: 800,
          letterSpacing: 3.2,
          textTransform: "uppercase",
        }}
      >
        {kicker}
      </div>
      <div
        style={{
          flex: 1,
          height: 2,
          background: "linear-gradient(270deg, transparent, rgba(247, 187, 50, 0.5))",
        }}
      />
    </div>

    {/* Palco de arte */}
    <div
      style={{
        position: "absolute",
        left: 80,
        top: 420,
        width: 920,
        height: 400,
        borderRadius: 32,
        background: "linear-gradient(180deg, rgba(29, 40, 52, 0.88) 0%, rgba(13, 19, 25, 0.94) 100%)",
        border: `1.5px solid ${obsidianBorder}`,
        boxShadow: "0 28px 64px rgba(0, 0, 0, 0.65)",
        overflow: "hidden",
      }}
    >
      <svg width={920} height={400} viewBox="0 0 920 400">
        {art}
      </svg>
    </div>

    {/* Manchete */}
    <div
      style={{
        position: "absolute",
        left: 76,
        right: 76,
        top: 852,
        height: 332,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        textAlign: "center",
        fontSize: titleSize,
        fontWeight: 800,
        lineHeight: 1.05,
        letterSpacing: -2.0,
        color: textPrimary,
        textShadow: "0 12px 36px rgba(0, 0, 0, 0.85)",
      }}
    >
      <div>{title}</div>
    </div>

    {/* Subtítulo */}
    {subtitle ? (
      <div
        style={{
          position: "absolute",
          left: 80,
          right: 80,
          top: 1210,
          display: "flex",
          justifyContent: "center",
        }}
      >
        <div
          style={{
            padding: "13px 32px",
            borderRadius: 18,
            background: goldSoft,
            border: `1.5px solid ${obsidianBorder}`,
            color: textPrimary,
            fontSize: 27,
            fontWeight: 700,
            textAlign: "center",
          }}
        >
          {subtitle}
        </div>
      </div>
    ) : null}

    {/* Assinatura */}
    <div
      style={{
        position: "absolute",
        left: 80,
        right: 80,
        top: 1346,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        gap: 18,
      }}
    >
      <Img
        src={staticFile("logo.png")}
        style={{
          width: 72,
          height: 72,
          borderRadius: 18,
          border: `2px solid ${gold}`,
          boxShadow: "0 10px 26px rgba(0, 0, 0, 0.6)",
        }}
      />
      <div style={{display: "flex", flexDirection: "column"}}>
        <span
          style={{
            fontWeight: 800,
            fontSize: 34,
            color: textPrimary,
            letterSpacing: -0.6,
            lineHeight: 1.05,
          }}
        >
          Carteira <span style={{color: gold}}>Educada</span>
        </span>
        <span
          style={{
            fontWeight: 600,
            fontSize: 22,
            color: textSecondary,
            marginTop: 4,
          }}
        >
          @carteiraeducada
        </span>
      </div>
    </div>

    <div
      style={{
        position: "absolute",
        left: 220,
        right: 220,
        top: 1545,
        height: 4,
        borderRadius: 4,
        background: `linear-gradient(90deg, transparent, ${gold}, transparent)`,
        opacity: 0.75,
      }}
    />
  </AbsoluteFill>
);
