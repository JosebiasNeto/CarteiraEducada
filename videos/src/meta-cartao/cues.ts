import words from "../voiceover/meta-cartao-words.json";
import {createCues, LEAD} from "../lib/cues";

export type MetaCartaoScene = "gancho" | "mito" | "meta" | "estouro" | "pago" | "cta";

export const {
  WORDS,
  SENTENCES,
  START,
  END,
  DURATION,
  at,
} = createCues<MetaCartaoScene>(words, "meta-cartao-words.json", (cue) => ({
  gancho: 0,
  mito: Math.max(0, cue("aluguel", 1) - LEAD),
  meta: Math.max(0, cue("em") - LEAD),
  estouro: Math.max(0, cue("passar") - LEAD),
  pago: Math.max(0, cue("quando") - LEAD),
  cta: Math.max(0, cue("defina", 1) - LEAD),
}));
