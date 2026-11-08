import { Composition } from "remotion";
import { Reel1 } from "./Reel1";

export const MyComposition = () => {
  return (
    <Composition
      id="Reel1"
      component={Reel1}
      durationInFrames={1160}
      fps={30}
      width={1080}
      height={1920}
    />
  );
};
