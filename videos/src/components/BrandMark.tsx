import {Img, staticFile} from "remotion";
import {fontFamily, gold, textPrimary, textSecondary} from "../theme";

export const BrandMark: React.FC<{top?: number}> = ({top = 34}) => (
  <div
    style={{
      position: "absolute",
      top,
      left: 0,
      right: 0,
      display: "flex",
      alignItems: "center",
      justifyContent: "center",
      gap: 14,
      fontFamily,
    }}
  >
    <Img
      src={staticFile("logo.png")}
      style={{
        width: 48,
        height: 48,
        borderRadius: 12,
        border: `1.5px solid ${gold}`,
        boxShadow: "0 8px 22px rgba(0, 0, 0, 0.45)",
        objectFit: "cover",
      }}
    />
    <div style={{display: "flex", alignItems: "baseline", gap: 8}}>
      <span
        style={{
          fontSize: 27,
          fontWeight: 800,
          letterSpacing: -0.4,
          color: textPrimary,
        }}
      >
        Carteira <span style={{color: gold}}>Educada</span>
      </span>
      <span
        style={{
          fontSize: 21,
          fontWeight: 600,
          color: textSecondary,
        }}
      >
        @carteiraeducada
      </span>
    </div>
  </div>
);
