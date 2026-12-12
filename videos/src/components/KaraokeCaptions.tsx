import {createTikTokStyleCaptions} from "@remotion/captions";
import {useMemo} from "react";
import {useCurrentFrame, useVideoConfig} from "remotion";
import {SNAPPY, springAt} from "../lib/motion";
import {fontFamily, gold, textPrimary} from "../theme";

export type Word = {text: string; startMs: number; endMs: number};

type Props = {
  words: Word[];
  accents?: Record<string, string>;
  fromMs: number;
  toMs: number;
  bottom?: number;
};

/** Legendas em páginas curtas com destaque dourado na palavra falada. */
export const KaraokeCaptions: React.FC<Props> = ({
  words,
  accents = {},
  fromMs,
  toMs,
  bottom = 250,
}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const nowMs = (frame / fps) * 1000;

  const pages = useMemo(() => {
    const captions = words
      .filter((word) => word.startMs >= fromMs && word.startMs < toMs)
      .map((word, index) => ({
        text: index === 0 ? word.text : ` ${word.text}`,
        startMs: word.startMs,
        endMs: word.endMs,
        timestampMs: null,
        confidence: null,
      }));
    return createTikTokStyleCaptions({captions, combineTokensWithinMilliseconds: 950}).pages;
  }, [words, fromMs, toMs]);

  const page = pages.find(
    (candidate, index) =>
      nowMs >= candidate.startMs &&
      nowMs < (pages[index + 1]?.startMs ?? candidate.startMs + candidate.durationMs + 400),
  );
  if (!page || nowMs >= toMs) return null;

  const enter = springAt(frame, fps, Math.round((page.startMs / 1000) * fps), SNAPPY);

  return (
    <div
      style={{
        position: "absolute",
        left: 72,
        right: 72,
        bottom,
        display: "flex",
        flexWrap: "wrap",
        justifyContent: "center",
        fontFamily,
        fontWeight: 800,
        fontSize: 58,
        lineHeight: 1.15,
        letterSpacing: -0.6,
        textAlign: "center",
        opacity: enter,
        transform: `translateY(${(1 - enter) * 24}px) scale(${0.95 + enter * 0.05})`,
      }}
    >
      {page.tokens.map((token) => {
        const key = token.text.trim().toLowerCase().replace(/[.,!?…:]/g, "");
        const active = nowMs >= token.fromMs && nowMs < token.toMs + 80;
        const spoken = nowMs >= token.fromMs;
        const accent = accents[key];
        const color = accent ?? (active ? gold : textPrimary);
        return (
          <span
            key={token.fromMs}
            style={{
              whiteSpace: "pre",
              color,
              opacity: spoken ? 1 : 0.42,
              display: "inline-block",
              transform: `scale(${active ? 1.05 : 1})`,
              textShadow: "0 8px 28px rgba(0, 0, 0, 0.9)",
            }}
          >
            {token.text}
          </span>
        );
      })}
    </div>
  );
};
