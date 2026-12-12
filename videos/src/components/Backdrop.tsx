import {AbsoluteFill, useCurrentFrame} from "remotion";
import {gold, ink, inkElevated, inkSubtle, positive} from "../theme";

type Orb = {
  color: string;
  size: number;
  x: number;
  y: number;
  speed: number;
  phase: number;
  opacity: number;
};

const ORBS: Orb[] = [
  {color: gold, size: 920, x: 160, y: 280, speed: 85, phase: 0, opacity: 0.14},
  {color: inkSubtle, size: 1280, x: 880, y: 1480, speed: 95, phase: 2, opacity: 0.72},
  {color: positive, size: 680, x: 940, y: 520, speed: 120, phase: 4, opacity: 0.08},
  {color: gold, size: 640, x: 110, y: 1380, speed: 130, phase: 1, opacity: 0.09},
];

export const Backdrop: React.FC = () => {
  const frame = useCurrentFrame();

  return (
    <AbsoluteFill
      style={{
        background: `linear-gradient(170deg, ${ink} 0%, ${inkElevated} 52%, #080C10 100%)`,
        overflow: "hidden",
      }}
    >
      {ORBS.map((orb, i) => {
        const dx = Math.sin(frame / orb.speed + orb.phase) * 75;
        const dy = Math.cos(frame / (orb.speed * 1.25) + orb.phase) * 60;
        return (
          <div
            key={i}
            style={{
              position: "absolute",
              width: orb.size,
              height: orb.size,
              left: orb.x - orb.size / 2 + dx,
              top: orb.y - orb.size / 2 + dy,
              borderRadius: "50%",
              opacity: orb.opacity,
              background: `radial-gradient(circle, ${orb.color} 0%, transparent 65%)`,
            }}
          />
        );
      })}
      <AbsoluteFill
        style={{
          backgroundImage:
            "radial-gradient(rgba(247, 187, 50, 0.13) 1.5px, transparent 1.5px)",
          backgroundSize: "44px 44px",
          backgroundPosition: `0px ${(frame * 0.35) % 44}px`,
          maskImage:
            "radial-gradient(ellipse 72% 62% at 50% 45%, black 0%, transparent 76%)",
        }}
      />
      <AbsoluteFill
        style={{
          background:
            "radial-gradient(ellipse 88% 72% at 50% 45%, transparent 56%, rgba(4, 7, 10, 0.76) 100%)",
        }}
      />
    </AbsoluteFill>
  );
};
