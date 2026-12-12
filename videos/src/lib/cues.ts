import type {Word} from "../components/KaraokeCaptions";

export const FPS = 30;
export const TRANSITION = 18;
/** Cada cena entra um pouco antes da palavra de abertura. */
export const LEAD = 8;
const TAIL = 60;

export const msToFrame = (ms: number) => Math.round((ms / 1000) * FPS);

/**
 * Calcula frames e janelas de frases a partir dos timestamps por palavra do edge-tts.
 */
export const createCues = <Scene extends string>(
  words: Word[],
  source: string,
  starts: (cue: (text: string, nth?: number) => number) => Record<Scene, number>,
) => {
  const clean = (value: string) => value.toLowerCase().replace(/[.,!?…:;()]/g, "");

  const find = (text: string, nth: number) => {
    const target = clean(text);
    const hit = words.filter((w) => clean(w.text) === target)[nth];
    if (!hit) throw new Error(`"${text}" (#${nth}) não encontrado em ${source}`);
    return hit;
  };

  const cueMs = (text: string, nth = 0) => find(text, nth).startMs;
  const cue = (text: string, nth = 0) => msToFrame(cueMs(text, nth));

  const cueMsAfter = (text: string, after: string, afterNth = 0) => {
    const from = cueMs(after, afterNth);
    const target = clean(text);
    const hit = words.find((w) => w.startMs >= from && clean(w.text) === target);
    if (!hit) throw new Error(`"${text}" depois de "${after}" não encontrado em ${source}`);
    return hit.startMs;
  };

  const cueAfter = (text: string, after: string, afterNth = 0) =>
    msToFrame(cueMsAfter(text, after, afterNth));

  const START = starts(cue);
  const scenes = Object.keys(START) as Scene[];
  const END = (words.length > 0 ? msToFrame(words[words.length - 1].endMs) : 0) + TAIL;
  const DURATION = Object.fromEntries(
    scenes.map((scene, i) => {
      const next = scenes[i + 1];
      return [scene, next ? START[next] - START[scene] + TRANSITION : END - START[scene]];
    }),
  ) as Record<Scene, number>;

  const at = (scene: Scene, text: string, nth = 0) => {
    const sceneStartMs = Math.max(0, ((START[scene] - LEAD) / FPS) * 1000);
    const target = clean(text);
    const inScene = words.filter((w) => w.startMs >= sceneStartMs && clean(w.text) === target)[nth];
    const hit = inScene ?? find(text, nth);
    return msToFrame(hit.startMs) - START[scene];
  };

  const atAfter = (scene: Scene, text: string, after: string, afterNth = 0) =>
    msToFrame(cueMsAfter(text, after, afterNth)) - START[scene];

  const SENTENCES: [number, number][] = [];
  if (words.length > 0) {
    let start = words[0].startMs;
    for (let i = 0; i < words.length - 1; i++) {
      if (words[i + 1].startMs - words[i].endMs > 420) {
        SENTENCES.push([start, words[i].endMs + 140]);
        start = words[i + 1].startMs;
      }
    }
    SENTENCES.push([start, words[words.length - 1].endMs + 140]);
  }

  return {WORDS: words, SENTENCES, cueMs, cueMsAfter, cue, cueAfter, START, END, DURATION, at, atAfter};
};
