import {AbsoluteFill, interpolate, OffthreadVideo, staticFile, useCurrentFrame, useVideoConfig} from "remotion";
import {Backdrop} from "../components/Backdrop";
import {SNAPPY, springAt} from "../lib/motion";
import {fontFamily, gold, goldSoft, obsidianBorder, textMuted, textPrimary} from "../theme";

/**
 * Captura REAL do app (iPhone 17 Pro, iOS 26.1, `tool/video/flow_main.dart` com os
 * dados de `tool/screenshots/seed_main.dart`). Nada aqui redesenha a interface.
 * O clipe foi cortado em 2,5 s e desacelerado 1,25x; as legendas seguem esse tempo.
 */
export const PIXEL_PERFECT_FRAMES = 750;

const PHONE_W = 720;
const PHONE_H = Math.round((PHONE_W * 2868) / 1320);
const PHONE_TOP = 64;

type Cue = {from: number; to: number; title: string; sub?: string};

const sec = (s: number) => Math.round(s * 30);
const CUES: Cue[] = [
  {from: 0, to: 2.4, title: "Metas dos cartões", sub: "Cada cartão tem uma meta no mês"},
  {from: 2.5, to: 8, title: "Informe a fatura atual", sub: "Azulzinho: meta de R$ 1.200,00"},
  {from: 8.1, to: 11.7, title: "Passou da meta?", sub: "O app mostra em vermelho: passou R$ 150,00"},
  {from: 11.9, to: 17, title: "Pagou? Marque como paga", sub: "O círculo do cartão vira ✓"},
  {from: 17.2, to: 25, title: "Pagou, vale o valor real", sub: "Mesmo abaixo da meta"},
];

const Caption: React.FC<{cue: Cue}> = ({cue}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const start = sec(cue.from);
  const end = sec(cue.to);
  if (frame < start || frame >= end) return null;
  const enter = springAt(frame, fps, start, SNAPPY);
  const out = interpolate(frame, [end - 6, end], [1, 0], {extrapolateLeft: "clamp"});
  return (
    <div
      style={{
        position: "absolute",
        left: 60,
        right: 60,
        top: PHONE_TOP + PHONE_H + 48,
        textAlign: "center",
        fontFamily,
        opacity: enter * out,
        transform: `translateY(${(1 - enter) * 24}px)`,
      }}
    >
      <div style={{fontSize: 64, fontWeight: 800, color: textPrimary, letterSpacing: -1}}>{cue.title}</div>
      {cue.sub ? (
        <div style={{fontSize: 38, fontWeight: 600, color: gold, marginTop: 10}}>{cue.sub}</div>
      ) : null}
    </div>
  );
};

export const MetaCartaoPixelPerfect: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const enter = springAt(frame, fps, 0, SNAPPY);
  return (
    <AbsoluteFill>
      <Backdrop />
      <div
        style={{
          position: "absolute",
          top: 22,
          left: 0,
          right: 0,
          textAlign: "center",
          fontFamily,
          fontSize: 26,
          fontWeight: 600,
          color: textMuted,
        }}
      >
        Captura real do app · dados fictícios
      </div>
      <div
        style={{
          position: "absolute",
          left: (1080 - PHONE_W) / 2,
          top: PHONE_TOP,
          width: PHONE_W,
          height: PHONE_H,
          borderRadius: 64,
          overflow: "hidden",
          border: `3px solid ${obsidianBorder}`,
          boxShadow: `0 0 90px ${goldSoft}`,
          opacity: enter,
        }}
      >
        <OffthreadVideo
          src={staticFile("pixel-perfect/meta-cartao-captura.mp4")}
          style={{width: PHONE_W, height: PHONE_H}}
        />
      </div>
      {CUES.map((cue) => (
        <Caption key={cue.title} cue={cue} />
      ))}
    </AbsoluteFill>
  );
};
