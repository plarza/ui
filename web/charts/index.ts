// Charts drawn on canvas, as Sauron's dashboard draws them: a pen on a field of faint dots
// (canvas.ts, Figure.svelte for a chart of a few strokes), and values over time with a scale that
// zooms (plot.ts). The app says what zone its times are in (configureAxis).
export { default as Figure } from "./Figure.svelte";
export { surface, round, PITCH, type Pen, type Paint, type Type } from "./canvas.ts";
export { palette, alpha, style, restyle } from "./theme.svelte.ts";
export * from "./plot.ts";
export { axis, configureAxis, timeMarks, sessionBands } from "./time-axis.ts";
