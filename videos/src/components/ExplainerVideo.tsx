import {springTiming, TransitionSeries} from "@remotion/transitions";
import {fade} from "@remotion/transitions/fade";
import {slide} from "@remotion/transitions/slide";
import {Fragment} from "react";
import {AbsoluteFill, Audio, Sequence, staticFile} from "remotion";
import {TRANSITION} from "../lib/cues";
import {Backdrop} from "./Backdrop";
import {BrandMark} from "./BrandMark";
import {KaraokeCaptions, type Word} from "./KaraokeCaptions";

const timing = springTiming({
  config: {damping: 200},
  durationInFrames: TRANSITION,
});

export type ExplainerScene = {
  name: string;
  durationInFrames: number;
  enter?: "slide" | "fade";
  node: React.ReactNode;
};

type Props = {
  voiceover: string;
  words: Word[];
  scenes: ExplainerScene[];
  sentences: [number, number][];
  accents?: Record<string, string>;
  cover?: React.ReactNode;
  coverFrames?: number;
};

/** Esqueleto padrão dos vídeos do Carteira Educada: fundo, áudio, cenas, legendas e capa. */
export const ExplainerVideo: React.FC<Props> = ({
  voiceover,
  words,
  scenes,
  sentences,
  accents,
  cover,
  coverFrames = 2,
}) => (
  <AbsoluteFill>
    <Backdrop />
    <Audio src={staticFile(voiceover)} volume={1.8} />

    <TransitionSeries>
      {scenes.map((scene, i) => (
        <Fragment key={scene.name}>
          {i > 0 ? (
            <TransitionSeries.Transition
              presentation={scene.enter === "slide" ? slide({direction: "from-bottom"}) : fade()}
              timing={timing}
            />
          ) : null}
          <TransitionSeries.Sequence name={scene.name} durationInFrames={scene.durationInFrames}>
            {scene.node}
          </TransitionSeries.Sequence>
        </Fragment>
      ))}
    </TransitionSeries>

    {sentences.map(([fromMs, toMs]) => (
      <KaraokeCaptions key={fromMs} words={words} fromMs={fromMs} toMs={toMs} accents={accents} />
    ))}
    <BrandMark />
    {cover ? (
      <Sequence durationInFrames={coverFrames}>
        {cover}
      </Sequence>
    ) : null}
  </AbsoluteFill>
);
