import {Easing, interpolate, spring, type SpringConfig} from "remotion";

export const SMOOTH: Partial<SpringConfig> = {damping: 14, stiffness: 120, mass: 0.8};
export const BOUNCY: Partial<SpringConfig> = {damping: 10, stiffness: 160, mass: 0.6};
export const SNAPPY: Partial<SpringConfig> = {damping: 18, stiffness: 220, mass: 0.7};

export const easeOut = Easing.bezier(0.16, 1, 0.3, 1);
export const easeInOut = Easing.bezier(0.65, 0, 0.35, 1);

export const springAt = (
  frame: number,
  fps: number,
  delay: number,
  config: Partial<SpringConfig> = SMOOTH,
) => spring({frame: frame - delay, fps, config});

export const ramp = (
  frame: number,
  range: [number, number],
  output: [number, number],
  easing = easeOut,
) =>
  interpolate(frame, range, output, {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing,
  });

/** Pulso curto (0 -> 1 -> 0) iniciando em `at`. */
export const pulse = (frame: number, at: number, length = 14) =>
  interpolate(frame, [at, at + length * 0.35, at + length], [0, 1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: easeInOut,
  });

export const lerp = (from: number, to: number, t: number) => from + (to - from) * t;
