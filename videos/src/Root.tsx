import {Composition, Still} from "remotion";
import {FPS} from "./lib/cues";
import {MetaCartaoCover} from "./meta-cartao/MetaCartaoCover";
import {MetaCartaoVideo} from "./meta-cartao/MetaCartaoVideo";
import {END as META_CARTAO_END} from "./meta-cartao/cues";
import {MetaCartaoPixelPerfect, PIXEL_PERFECT_FRAMES} from "./pixel-perfect/MetaCartaoPixelPerfect";
import {HEIGHT, WIDTH} from "./theme";

export const RemotionRoot: React.FC = () => (
  <>
    <Composition
      id="MetaCartao"
      component={MetaCartaoVideo}
      durationInFrames={META_CARTAO_END}
      fps={FPS}
      width={WIDTH}
      height={HEIGHT}
    />
    <Composition
      id="MetaCartaoPixelPerfect"
      component={MetaCartaoPixelPerfect}
      durationInFrames={PIXEL_PERFECT_FRAMES}
      fps={FPS}
      width={WIDTH}
      height={HEIGHT}
    />
    <Still
      id="MetaCartaoCapa"
      component={MetaCartaoCover}
      width={WIDTH}
      height={HEIGHT}
    />
  </>
);
