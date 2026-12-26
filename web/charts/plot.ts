// The site's own chart library (canvas.ts), its chart of values over time, drawn as the site draws. Time is linear, on a
// grid of one step with every step present (a gap is an empty slot), so an hour is as wide at
// night as by day, unless the grid leaves some stretches out (a weekend), which close up to nothing; the whole grid fills the plot, its first slot at the left edge and its last at
// the right, and nothing scrolls or zooms past those ends.
//
// The look is one line on a field of faint dots: the line in one strong colour, filled under with
// the same colour fading out; no rules, and on the scale only the highest and the lowest value in
// view, each at its own height; a dashed line across at the latest value, which ends in a dot with
// a soft ring; the times along a hairline at the foot. Pointing at it draws a dashed line down at
// that moment, named at its head, and fades everything after it, so the eye stays on what led up
// to it.
//
// A stock app's gestures: the mouse reads the point under it, and pressed and dragged it measures
// the move between two points, the stretch between shaded under the line, green up and red down,
// until it is let go; the wheel zooms about the pointer and a double click shows it all again. On a
// touch screen one finger reads the point under it and dragging sideways moves along the line,
// while a swipe up or down scrolls the page; two fingers measure between them.
//
// Two canvases: what holds still (the hours, the scale, the series, the levels) is drawn once per
// move of the window, and what follows the pointer (the reading, a measure) on one of its own over
// it, so reading a chart never draws its series again.
import { alpha, palette } from "./theme.svelte.ts";
import { PITCH } from "./canvas.ts";
import { axis, sessionBands, timeMarks } from "./time-axis.ts";

/** Slots of one step from `start`: `times` holds each slot's start, every step present unless the
 *  grid was made to skip some, when the slots either side of a skipped stretch sit side by side. */
export type Grid = { start: number; step: number; times: number[] };
export type Candle = { o: number; h: number; l: number; c: number };
/** What the chart is of: a line through each slot's value (across empty slots; in steps when a
 *  value holds until the next), or a candle a slot. `area`: the line filled down to the plot's foot.
 *  `dots`: a dot at each value too (a line of one point is otherwise nothing). */
export type Main =
  | { type: "line"; values: (number | null)[]; color: string | null; width?: number; steps?: boolean; dots?: boolean; area?: { top: string; bottom: string } }
  | { type: "candles"; bars: (Candle | null)[]; up: string; down: string };
/** The line against a value: filled to it (`fill`) and drawn (`line`) in one colour above it and
 *  another below, over slots `from` to `to` (all of them when left out). */
export type Baseline = { base: number; above: string; below: string; fill?: boolean; line?: boolean; width?: number; from?: number; to?: number };
/** A value across the plot, dashed (unless `rule` is false), named with its value at the right
 *  edge when `name` is given. `span`: the scale always reaches it. */
export type Level = { value: number; color: string; name?: string; rule?: boolean; span?: boolean };
/** Each slot's volume, drawn along the foot; slots sharing one object are one bar. */
export type Volume = { bars: ({ v: number; up: boolean } | null)[]; up: string; down: string; share?: number };
/** Two points read off the chart: the move from the earlier to the later. */
export type Span = { a: { t: number; v: number }; b: { t: number; v: number } };
export type ZoomWindow = { from: number; to: number };
/** Where things are, in the plot's pixels: for what a caller lays over it. */
export type Frame = { width: number; height: number; x0: number; dx: number; y: (v: number) => number; at: (t: number) => number; levels: { y: number; w: number }[] };

export type Options = {
  grid: Grid;
  main: Main;
  baseline?: Baseline;
  lines?: { values: (number | null)[]; color: string; width?: number; dash?: number[] }[];
  volume?: Volume;
  levels?: Level[];
  /** The market's regular hours, shaded. */
  hours?: boolean;
  /** The latest value marked: a dot on it with a soft ring ("dot"), and a dashed line across at
   *  its height too ("line", when left out). */
  last?: "line" | "dot" | false;
  format: (v: number) => string;
  /** What `format` shows for a value of 1 (a price in another currency): the scale's numbers are
   *  round as shown. */
  unit?: number;
  /** Room kept above and below the values, as shares of the plot's height. */
  pad?: { top: number; bottom: number };
  /** The scale's ends, from the values': to widen a flat stretch, say. */
  extent?: (lo: number, hi: number) => [number, number];
  /** The values the scale names, the same whatever is in view (0, 50 and 100 for a share), in place
   *  of the highest and lowest in view. */
  marks?: number[];
  zoom?: ZoomWindow | null;
  /** Drawn in from the left the first time, not on a redraw. */
  enter?: boolean;
  onframe?: (f: Frame) => void;
  /** Heights (px) on the scale that something of the caller's covers: no number is drawn under them. */
  covered?: () => number[];
  /** The slot under the pointer (null when it leaves). */
  onread?: (slot: number | null) => void;
  onspan?: (span: Span | null) => void;
};

const AXIS = 28, LEAST = 8;
/** How long a marked stretch takes to come in or go (ms). */
const GLIDE = 256;
/** The latest value's ring is 8 px across from its centre: room kept for it at either edge. */
const RING = 11;
const fmt = (t: number, o: Intl.DateTimeFormatOptions) => new Date(t).toLocaleString("en-US", { timeZone: axis.zone(), hour12: false, ...o });
/** A moment (ms) in the site's clock: Nov 11, 07:57 (07:57:09 with `seconds`). */
export const timeLabel = (t: number, seconds = false) => fmt(t, { month: "short", day: "numeric", hour: "2-digit", minute: "2-digit", ...(seconds ? { second: "2-digit" } : {}) });
/** Two moments as a stretch in the site's clock: 11:55–13:40 within a day, else with the dates. */
export function stretch(a: number, b: number) {
  const day = (t: number) => fmt(t, { month: "short", day: "numeric" }), hm = (t: number) => fmt(t, { hour: "2-digit", minute: "2-digit" });
  return day(a) === day(b) ? `${hm(a)}–${hm(b)}` : `${day(a)}, ${hm(a)} – ${day(b)}, ${hm(b)}`;
}

/** A grid from `from` to `to` (ms) of one step: a minute, or as coarse as a day for a long range,
 *  so no more than `most` slots. `skip`: time to leave out (a weekend, a holiday); a slot whose
 *  middle falls in it is dropped, and its slots count toward `most` no longer. */
const STEPS = [1, 2, 5, 10, 15, 30, 60, 120, 240, 360, 720, 1440].map((m) => m * 60_000);
export function timeGrid(from: number, to: number, opts: { most?: number; least?: number; skip?: (t: number) => boolean } = {}): Grid {
  const most = opts.most ?? 3000, least = opts.least ?? STEPS[0], skip = opts.skip;
  const slots = (step: number) => {
    const start = Math.floor(from / step) * step, times: number[] = [];
    for (let t = start; t <= to; t += step) if (!skip?.(t + step / 2)) times.push(t);
    return { start, step, times };
  };
  for (const step of STEPS) {
    if (step < least) continue;
    if (!skip) { if ((to - from) / step <= most) return slots(step); continue; }
    const g = slots(step);
    if (g.times.length <= most) return g;
  }
  return slots(STEPS.at(-1)!);
}
/** Where a moment falls on a grid, in slots (fractional): one in a stretch the grid skips sits at
 *  the start of the slot after it. */
export function slotAt(g: Grid, t: number): number {
  const ts = g.times, n = ts.length;
  if (!n) return (t - g.start) / g.step;
  if (t <= ts[0]) return (t - ts[0]) / g.step;
  if (t >= ts[n - 1]) return n - 1 + (t - ts[n - 1]) / g.step;
  let lo = 0, hi = n - 1;
  while (hi - lo > 1) { const m = (lo + hi) >> 1; if (ts[m] <= t) lo = m; else hi = m; }
  return lo + Math.min(1, (t - ts[lo]) / g.step);
}
/** The moment at a slot (fractional), the inverse of slotAt. */
export function timeAt(g: Grid, slot: number): number {
  const ts = g.times, n = ts.length;
  if (!n) return g.start + slot * g.step;
  const k = Math.max(0, Math.min(n - 1, Math.floor(slot)));
  return ts[k] + (slot - k) * g.step;
}
/** Whether a grid leaves a moment out. */
export function skipped(g: Grid, t: number): boolean {
  const s = slotAt(g, t), k = Math.floor(s);
  return k >= 0 && k < g.times.length && Number.isInteger(s) && g.times[k] !== t;
}
/** Each slot's value from `points` ([ms, value], in time order): the last at or before the slot's
 *  end when `carry` (a level that holds, as an account's value), else the last inside the slot. */
export function onGrid(g: Grid, points: [number, number | null][], carry: boolean): (number | null)[] {
  const out: (number | null)[] = [];
  let i = 0, held: number | null = null;
  for (const t of g.times) {
    let inside: number | null = null;
    while (i < points.length && points[i][0] < t + g.step) { if (points[i][1] != null) { held = points[i][1]; if (points[i][0] >= t) inside = held; } i++; }
    out.push(carry ? held : inside);
  }
  return out;
}

export type Plot = ReturnType<typeof plot>;

export function plot(el: HTMLElement, o: Options) {
  const p = palette(), g = o.grid, n = g.times.length, main = o.main;
  const pad = o.pad ?? { top: 0.08, bottom: 0.08 };
  const still = typeof matchMedia === "function" && matchMedia("(prefers-reduced-motion: reduce)").matches;
  const layer = (z: number) => {
    const c = document.createElement("canvas");
    c.style.cssText = `position:absolute;left:0;top:0;width:100%;height:100%;z-index:${z};pointer-events:none`;
    el.appendChild(c);
    return c;
  };
  el.style.isolation = "isolate";
  el.style.touchAction = "pan-y";
  const base = layer(0), top = layer(1);
  const bx = base.getContext("2d")!, tx = top.getContext("2d")!;
  const font = (weight = 500) => `${weight} 11px ${p.font}`;

  // The window shown, in slots (fractional): never past the grid's ends, never fewer than LEAST.
  const all = { from: 0, to: Math.max(1, n - 1) };
  const within = (r: { from: number; to: number }) => {
    const span = Math.min(all.to, Math.max(Math.min(LEAST, all.to), r.to - r.from));
    const from = Math.max(0, Math.min(all.to - span, r.from));
    return { from, to: from + span };
  };
  const slotOf = (t: number) => slotAt(g, t);
  let shown = o.zoom ? within({ from: slotOf(o.zoom.from), to: slotOf(o.zoom.to) }) : all;
  let moved = false, dead = false;

  // The plot's box (the canvas less the scale on its right and the times along its foot), and the scale.
  let cw = 0, ch = 0, W = 0, H = 0, lo = 0, hi = 1, low: number | null = null, high: number | null = null, tags: { y: number; w: number }[] = [];
  // The scale's numbers and the times along the foot, drawn with what follows the pointer so its
  // own value and time can take the place of any they would cover.
  let numbers: { y: number; text: string }[] = [], times: { x: number; text: string; midnight: boolean }[] = [];
  let revealed = o.enter && !still ? 0 : 1;
  const closes = main.type === "line" ? main.values : main.bars.map((c) => c?.c ?? null);
  const value = (i: number) => closes[i] ?? null;
  // The slot with a value nearest slot i.
  const valued = (i: number) => {
    for (let d = 0; d < n; d++) for (const k of d ? [i - d, i + d] : [i]) if (k >= 0 && k < n && value(k) != null) return k;
    return null;
  };
  // The colour the chart is drawn in at a slot: its side's against a base, a candle's own, else the line's.
  const inkAt = (i: number) => {
    const bl = o.baseline, v = value(i);
    if (bl?.line && v != null && i >= (bl.from ?? 0) && i <= (bl.to ?? n)) return v >= bl.base ? bl.above : bl.below;
    if (main.type === "candles") { const c = main.bars[i]; return c && c.c < c.o ? main.down : main.up; }
    return main.color ?? p.text;
  };
  const x = (i: number) => ((i - shown.from) / (shown.to - shown.from)) * W;
  const at = (t: number) => x(slotOf(t));
  // Where a time mark or the market's hours go: nowhere for a moment the grid leaves out.
  const mark = (t: number) => (skipped(g, t) ? null : at(t));
  // The room above and below the values: the share asked for, and never less than the latest
  // value's ring and the scale's numbers need, however short the chart.
  const above = () => Math.max(pad.top * H, RING), below = () => H - Math.max(pad.bottom * H, RING);
  const y = (v: number) => { const t = above(), b = below(); return b - ((v - lo) / (hi - lo)) * (b - t); };
  const dx = () => W / (shown.to - shown.from);

  function scale() {
    const a = Math.max(0, Math.floor(shown.from)), b = Math.min(n - 1, Math.ceil(shown.to));
    let mn = Infinity, mx = -Infinity;
    const take = (v: number | null | undefined) => { if (v != null && Number.isFinite(v)) { if (v < mn) mn = v; if (v > mx) mx = v; } };
    const over = (from: number, to: number) => {
      for (let i = from; i <= to; i++) {
        if (main.type === "line") take(main.values[i]); else { take(main.bars[i]?.l); take(main.bars[i]?.h); }
        for (const l of o.lines ?? []) take(l.values[i]);
      }
    };
    over(a, b);
    // A window between two points still has a scale: the points either side of it.
    if (mn === Infinity) { take(value(valued(a) ?? -1)); take(value(valued(b) ?? -1)); }
    if (mn === Infinity) over(0, n - 1);
    // The chart's own highest and lowest in view, before anything widens the scale: the two the scale names.
    low = high = null;
    for (let i = a; i <= b; i++) {
      const l = main.type === "line" ? main.values[i] : main.bars[i]?.l, h = main.type === "line" ? main.values[i] : main.bars[i]?.h;
      if (l != null && (low == null || l < low)) low = l;
      if (h != null && (high == null || h > high)) high = h;
    }
    for (const l of o.levels ?? []) if (l.span) take(l.value);
    if (mn === Infinity) { mn = 0; mx = 1; }
    [mn, mx] = o.extent?.(mn, mx) ?? [mn, mx];
    if (mx - mn < 1e-9) { const half = Math.max(Math.abs(mx) * 0.0005, 1e-6); mn -= half; mx += half; }
    lo = mn; hi = mx;
  }

  // The line from slot `from` to `to`, as path steps on `c`: its first and last x, or null when no
  // slot between holds a value. The slot before and the one after are joined to, so a window cut
  // through the line draws it to both edges.
  function trace(c: CanvasRenderingContext2D, values: (number | null)[], from: number, to: number, steps: boolean, open: boolean) {
    let first: number | null = null, last = 0, py = 0;
    for (let i = from; i <= to; i++) {
      const v = values[i];
      if (v == null) continue;
      const px = x(i), vy = y(v);
      if (first == null) { first = px; if (open) c.moveTo(px, vy); else c.lineTo(px, vy); }
      else { if (steps) c.lineTo(px, py); c.lineTo(px, vy); }
      last = px; py = vy;
    }
    return first == null ? null : { first, last, y: py };
  }
  // The slots to draw for a window: one past each end that holds a value.
  function drawn() {
    let a = Math.max(0, Math.floor(shown.from)), b = Math.min(n - 1, Math.ceil(shown.to));
    if (main.type === "line") {
      while (a > 0 && main.values[a] == null) a--;
      while (b < n - 1 && main.values[b] == null) b++;
    }
    return [a, b] as const;
  }

  function size() {
    // Its own size, not as a transform shows it (a scaled preview), so type keeps its size.
    const d = Math.max(1, window.devicePixelRatio || 1);
    cw = Math.round(el.clientWidth); ch = Math.round(el.clientHeight);
    for (const c of [base, top]) { c.width = Math.round(cw * d); c.height = Math.round(ch * d); c.getContext("2d")!.setTransform(d, 0, 0, d, 0, 0); }
  }

  // Where everything is: the scale for the window shown and the plot's box, told to the caller
  // when either has changed. Cheap, and done at once; the drawing waits for the next frame.
  let placed = false;
  function place() {
    if (dead || cw < 2 || ch < 2) return false;
    scale();
    H = Math.max(1, ch - AXIS);
    bx.font = font(600);
    const widest = Math.max(...[lo, hi, ...(o.marks ?? []), ...(o.levels ?? []).filter((l) => l.name).map((l) => l.value)].map((v) => bx.measureText(o.format(v)).width));
    W = Math.max(1, cw - Math.ceil(widest) - 18);
    if (!placed) {
      placed = true;
      tags = (o.levels ?? []).filter((l) => l.name && y(l.value) >= 0 && y(l.value) <= H).map((l) => ({ y: y(l.value), w: Math.ceil(bx.measureText(l.name!).width) + 14 }));
      o.onframe?.({ width: W, height: H, x0: x(0), dx: dx(), y, at, levels: tags });
    }
    return true;
  }
  function draw() {
    if (!place()) return;
    const d = dx(), t0 = timeAt(g, shown.from), t1 = timeAt(g, shown.to);
    bx.clearRect(0, 0, cw, ch);

    // The field: faint dots, a hairline at its foot, and the market's regular hours a shade lighter.
    bx.fillStyle = alpha(p.text3, 0.3);
    for (let py = PITCH / 2; py < H; py += PITCH) for (let px = PITCH / 2; px < W; px += PITCH) bx.fillRect(Math.round(px), Math.round(py), 1, 1);
    if (o.hours) {
      bx.fillStyle = alpha(p.text3, 0.06);
      for (const b of sessionBands(t0 - g.step, t1 + g.step, W, mark)) bx.fillRect(b.left, 0, b.width, H);
    }
    bx.fillStyle = p.line;
    bx.fillRect(0, H, cw, 1);

    // The levels' names first, so the scale's own numbers keep off them. The scale names its
    // marks, or else two values, the highest and the lowest in view, each at its height.
    const levels = (o.levels ?? []).map((l) => ({ ...l, y: y(l.value) })).filter((l) => l.y >= 0 && l.y <= H);
    numbers = [];
    const named = o.marks
      ? o.marks.filter((v) => v >= lo && v <= hi).sort((a, b) => b - a).reduce<number[]>((kept, v) => (!kept.length || y(v) - y(kept.at(-1)!) > 18 ? [...kept, v] : kept), [])
      : high != null && low != null && y(low) - y(high) > 18 ? [high, low] : high != null ? [high] : [];
    for (const v of named) {
      const py = Math.max(9, Math.min(H - 9, y(v)));
      if (!levels.some((l) => l.name && Math.abs(l.y - py) < 15)) numbers.push({ y: py, text: o.format(v) });
    }
    times = timeMarks(t0, t1, W, mark, (shown.to - shown.from) * g.step);

    bx.save();
    bx.beginPath(); bx.rect(0, 0, W * revealed, H); bx.clip();
    const [a, b] = drawn();

    // Volume along the foot: slots sharing a bar are one block, a hair between blocks.
    if (o.volume) {
      const v = o.volume, room = H * (v.share ?? 0.16);
      let most = 0;
      for (let i = a; i <= b; i++) most = Math.max(most, v.bars[i]?.v ?? 0);
      for (let i = a; i <= b && most > 0;) {
        const bar = v.bars[i];
        let j = i;
        while (j < b && v.bars[j + 1] === bar) j++;
        if (bar) {
          const l = Math.round(x(i) - d / 2), r = Math.round(x(j) + d / 2), h = Math.max(1, Math.round((bar.v / most) * room));
          bx.fillStyle = bar.up ? v.up : v.down;
          bx.fillRect(l, H - h, Math.max(1, r - l - (r - l > 3 ? 1 : 0)), h);
        }
        i = j + 1;
      }
    }

    const fillTo = (c: CanvasRenderingContext2D, values: (number | null)[], from: number, to: number, steps: boolean, floor: number) => {
      c.beginPath();
      const ends = trace(c, values, from, to, steps, true);
      if (!ends) return false;
      c.lineTo(ends.last, floor); c.lineTo(ends.first, floor); c.closePath();
      return true;
    };
    const fade = (from: number, to: number, c0: string, c1: string) => { const f = bx.createLinearGradient(0, from, 0, to); f.addColorStop(0, c0); f.addColorStop(1, c1); return f; };

    // Against the base: filled to it, strongest far from it.
    const sides = (bl: Baseline) => { const by = y(bl.base); return [{ top: 0, height: Math.max(0, by), color: bl.above, fill: [0.3, 0.03] }, { top: by, height: Math.max(0, H - by), color: bl.below, fill: [0.03, 0.3] }]; };
    const shade = (values: (number | null)[], steps: boolean) => {
      const bl = o.baseline;
      if (!bl?.fill) return;
      const from = Math.max(a, bl.from ?? a), to = Math.min(b, bl.to ?? b);
      for (const s of sides(bl)) {
        bx.save();
        bx.beginPath(); bx.rect(0, s.top, W, s.height); bx.clip();
        if (fillTo(bx, values, from, to, steps, y(bl.base))) { bx.fillStyle = fade(s.top, s.top + s.height, alpha(s.color, s.fill[0]), alpha(s.color, s.fill[1])); bx.fill(); }
        bx.restore();
      }
    };
    if (main.type === "line") {
      const steps = !!main.steps;
      // Filled under with its own colour, fading out, unless it is filled against a base instead.
      const area = main.area ?? (main.color && !o.baseline ? { top: alpha(main.color, 0.24), bottom: alpha(main.color, 0) } : null);
      if (area && fillTo(bx, main.values, a, b, steps, H)) { bx.fillStyle = fade(above(), H, area.top, area.bottom); bx.fill(); }
      shade(main.values, steps);
      for (const l of o.lines ?? []) {
        bx.beginPath();
        if (!trace(bx, l.values, a, b, false, true)) continue;
        bx.strokeStyle = l.color; bx.lineWidth = l.width ?? 1; bx.setLineDash(l.dash ?? []); bx.lineJoin = "round";
        bx.stroke();
      }
      bx.setLineDash([]);
      bx.lineJoin = "round"; bx.lineCap = "round";
      if (main.color) {
        bx.beginPath();
        if (trace(bx, main.values, a, b, steps, true)) { bx.strokeStyle = main.color; bx.lineWidth = main.width ?? 2; bx.stroke(); }
      }
      if (main.dots) for (let i = a; i <= b; i++) {
        const v = main.values[i];
        if (v == null) continue;
        bx.fillStyle = main.color ?? p.text; bx.beginPath(); bx.arc(x(i), y(v), 3, 0, 7); bx.fill();
      }
      // And drawn in its side's colour over those slots.
      const bl = o.baseline, from = Math.max(a, bl?.from ?? a), to = Math.min(b, bl?.to ?? b);
      if (bl?.line) for (const s of sides(bl)) {
        bx.save();
        bx.beginPath(); bx.rect(0, s.top, W, s.height); bx.clip();
        bx.beginPath();
        if (trace(bx, main.values, from, to, steps, true)) { bx.strokeStyle = s.color; bx.lineWidth = bl.width ?? main.width ?? 2; bx.stroke(); }
        bx.restore();
      }
    } else {
      shade(closes, false);
      // A candle a slot: its wick a hair, its body most of the slot.
      const body = Math.max(1, Math.min(13, Math.floor(d * 0.72))), half = body / 2;
      for (let i = a; i <= b; i++) {
        const c = main.bars[i];
        if (!c) continue;
        const cx = Math.round(x(i)), up = c.c >= c.o;
        bx.fillStyle = up ? main.up : main.down;
        const yh = Math.round(y(c.h)), yl = Math.round(y(c.l)), yo = Math.round(y(c.o)), yc = Math.round(y(c.c));
        bx.fillRect(cx, yh, 1, Math.max(1, yl - yh));
        if (body > 1) bx.fillRect(Math.round(cx - half) + (body % 2 ? 1 : 0), Math.min(yo, yc), body, Math.max(1, Math.abs(yc - yo)));
      }
    }
    bx.restore();

    // The latest value: a dashed line across at its height, ending in a dot with a soft ring.
    const end = o.last === false || revealed < 1 ? null : valued(n - 1);
    if (end != null && x(end) >= 0 && x(end) <= W + 1) {
      const ex = x(end), ey = y(value(end)!), ink = inkAt(end);
      if (o.last !== "dot") {
        bx.strokeStyle = alpha(p.text3, 0.7); bx.lineWidth = 1; bx.setLineDash([4, 4]);
        bx.beginPath(); bx.moveTo(0, Math.round(ey) + 0.5); bx.lineTo(ex, Math.round(ey) + 0.5); bx.stroke();
        bx.setLineDash([]);
      }
      bx.fillStyle = alpha(ink, 0.22); bx.beginPath(); bx.arc(ex, ey, 8, 0, 7); bx.fill();
      bx.fillStyle = p.surface; bx.beginPath(); bx.arc(ex, ey, 4.5, 0, 7); bx.fill();
      bx.fillStyle = ink; bx.beginPath(); bx.arc(ex, ey, 3, 0, 7); bx.fill();
    }

    // The levels: a dashed rule, and at the right edge its name before its value.
    bx.font = font(600); bx.textBaseline = "middle";
    for (const l of levels) {
      const py = Math.round(l.y) + 0.5;
      if (l.rule !== false) {
        bx.strokeStyle = l.color; bx.lineWidth = 1; bx.setLineDash([2, 3]);
        bx.beginPath(); bx.moveTo(0, py); bx.lineTo(W, py); bx.stroke();
        bx.setLineDash([]);
      }
      if (!l.name) continue;
      const wn = Math.ceil(bx.measureText(l.name).width) + 14, wv = cw - W - 2;
      bx.fillStyle = alpha(l.color, 0.82);
      bx.beginPath(); bx.roundRect(W - wn, py - 9.5, wn + 6, 19, [5, 0, 0, 5]); bx.fill();
      bx.fillStyle = l.color;
      bx.beginPath(); bx.roundRect(W + 1, py - 9.5, wv, 19, [0, 5, 5, 0]); bx.fill();
      bx.fillStyle = p.surface;
      bx.textAlign = "center"; bx.fillText(l.name, W - wn / 2, py + 0.5);
      bx.textAlign = "left"; bx.fillText(o.format(l.value), W + 8, py + 0.5);
    }
    over();
  }

  // What follows the pointer: the reading (a line down to the time, a line across to the value
  // under the pointer, a dot on the line) or the measure.
  let cross: { i: number; y: number | null } | null = null, measured: { a: number; b: number } | null = null;
  // A stretch the page marks (`spotlight`): how far it has come in (`lit`, 0 to 1), and the window someone
  // had picked, kept while the one shown has moved to bring the stretch into view.
  let marked: { a: number; b: number; color?: string } | null = null, lit = 0, picked: { from: number; to: number } | null = null, gliding = 0, aim = 0;
  // The scale's numbers, but for one the pointer's value covers; the times, but for those its time does.
  function names(py: number | null, covered: { l: number; r: number } | null) {
    tx.textBaseline = "middle"; tx.textAlign = "left"; tx.font = font(500); tx.fillStyle = p.text3;
    const under = o.covered?.() ?? [];
    for (const m of numbers) if ((py == null || Math.abs(m.y - py) > 17) && !under.some((u) => Math.abs(m.y - u) < 17)) tx.fillText(m.text, W + 9, m.y);
    tx.textAlign = "center";
    for (const m of times) {
      const half = m.text.length * 3.5;
      if (covered && m.x + half > covered.l - 6 && m.x - half < covered.r + 6) continue;
      tx.font = font(m.midnight ? 600 : 500);
      tx.fillStyle = m.midnight ? p.text2 : p.text3;
      tx.fillText(m.text, m.x, H + AXIS / 2 + 1);
    }
  }
  function over() {
    tx.clearRect(0, 0, cw, ch);
    // Whatever the pointer reads or measures comes before what the page marks.
    const m = measured ?? (cross ? null : marked), k = measured ? 1 : lit;
    const v = m || !cross ? null : value(cross.i), px = cross ? Math.round(x(cross.i)) + 0.5 : 0;
    if (v == null || px < 0 || px > W + 1) names(null, null);
    if (m) {
      const va = value(m.a)!, vb = value(m.b)!, colour = (m === marked && marked.color) || (vb >= va ? p.gain : p.loss);
      tx.save();
      tx.globalAlpha = k;
      if (m === marked) {
        // The rest of the plot fades, so a stretch of minutes still stands out on a month.
        const l = Math.max(0, Math.min(W, x(m.a))), r = Math.max(l, Math.min(W, x(m.b)));
        tx.fillStyle = alpha(p.surface, 0.72);
        tx.fillRect(0, 0, l, H); tx.fillRect(r, 0, W - r, H);
      }
      if (main.type === "line") {
        tx.save();
        tx.beginPath(); tx.rect(0, 0, W, H); tx.clip();
        tx.beginPath();
        const ends = trace(tx, main.values, m.a, m.b, !!main.steps, true);
        if (ends) {
          tx.lineTo(ends.last, H); tx.lineTo(ends.first, H); tx.closePath();
          const f = tx.createLinearGradient(0, above(), 0, H); f.addColorStop(0, alpha(colour, 0.32)); f.addColorStop(1, alpha(colour, 0.02));
          tx.fillStyle = f; tx.fill();
        }
        tx.restore();
      }
      for (const [i, v] of [[m.a, va], [m.b, vb]] as const) {
        const px = Math.round(x(i)) + 0.5;
        if (px < 0 || px > W + 1) continue;
        tx.strokeStyle = alpha(p.text3, 0.9); tx.lineWidth = 1; tx.setLineDash([3, 3]);
        tx.beginPath(); tx.moveTo(px, 0); tx.lineTo(px, H); tx.stroke();
        tx.setLineDash([]);
        tx.fillStyle = p.surface; tx.beginPath(); tx.arc(px, y(v), 7, 0, 7); tx.fill();
        tx.fillStyle = colour; tx.beginPath(); tx.arc(px, y(v), 5, 0, 7); tx.fill();
      }
      tx.restore();
      return;
    }
    if (!cross || v == null || px < 0 || px > W + 1) return;
    // Everything after the moment pointed at fades; a dashed line down at it, named at its head.
    tx.fillStyle = alpha(p.surface, 0.62);
    tx.fillRect(px, 0, Math.max(0, W - px), H);
    tx.strokeStyle = alpha(p.text3, 0.9); tx.lineWidth = 1; tx.setLineDash([4, 4]);
    tx.beginPath(); tx.moveTo(px, 0); tx.lineTo(px, H); tx.stroke();
    tx.setLineDash([]);
    const vy = y(v), ink = inkAt(cross.i);
    tx.fillStyle = alpha(ink, 0.22); tx.beginPath(); tx.arc(px, vy, 8, 0, 7); tx.fill();
    tx.fillStyle = p.surface; tx.beginPath(); tx.arc(px, vy, 4.5, 0, 7); tx.fill();
    tx.fillStyle = ink; tx.beginPath(); tx.arc(px, vy, 3, 0, 7); tx.fill();
    const [date, time] = timeLabel(g.times[cross.i], g.step < 60_000).split(", ");
    tx.textBaseline = "middle";
    tx.font = font(600); const wd = tx.measureText(date).width;
    tx.font = font(500); const wt = tx.measureText(time ?? "").width;
    const before = px - 10 - wd - 8 - wt >= 0, l = before ? px - 10 - wd - 8 - wt : px + 10;
    tx.textAlign = "left";
    tx.font = font(600); tx.fillStyle = p.text; tx.fillText(date, l, 12);
    tx.font = font(500); tx.fillStyle = p.text3; tx.fillText(time ?? "", l + wd + 8, 12);
    names(null, null);
  }

  // One draw a frame, however many things asked for it.
  let asked = 0;
  const redraw = () => { if (!asked && !dead) asked = requestAnimationFrame(() => { asked = 0; draw(); }); };
  // Someone moving the window has picked it: a stretch marked no longer moves it back.
  const move = (r: { from: number; to: number }) => {
    if (picked) { picked = null; cancelAnimationFrame(gliding); gliding = 0; lit = aim; if (!aim) marked = null; }
    go(r);
  };
  const go = (r: { from: number; to: number }) => {
    const next = within(r);
    if (next.from === shown.from && next.to === shown.to) return;
    shown = next; placed = false;
    place();
    redraw();
  };

  // The mark and the window go to where they belong together, from wherever they are.
  const glide = (window: { from: number; to: number }, light: number, now: boolean) => {
    cancelAnimationFrame(gliding);
    gliding = 0;
    aim = light;
    const w = { ...shown }, l = lit, began = performance.now();
    const step = (at: number) => {
      const t = now || still ? 1 : Math.max(0, Math.min(1, (at - began) / GLIDE)), k = 1 - (1 - t) ** 3;
      lit = l + (light - l) * k;
      go({ from: w.from + (window.from - w.from) * k, to: w.to + (window.to - w.to) * k });
      if (t >= 1 && !light) { marked = null; picked = null; }
      over();
      gliding = t < 1 && !dead ? requestAnimationFrame(step) : 0;
    };
    if (now || still) step(began); else gliding = requestAnimationFrame(step);
  };
  const spotlight = (s: { a: number; b: number; color?: string; before?: boolean } | null, now = false) => {
    // The slot a moment falls in, never the nearest: a slot holds its last value, so the next one's
    // already has what came after the moment (a fall's low marked on the rise that ended it).
    const slot = (t: number) => Math.max(0, Math.min(n - 1, Math.floor(slotOf(t))));
    const z = s && slot(s.b), b = z == null ? null : valued(z);
    // Two ends in one slot would show no move: the start is then the slot before.
    const a = s && z != null ? valued(Math.max(0, Math.min(slot(s.a) - (s.before ? 1 : 0), z - 1))) : null;
    if (!s || a == null || b == null) { if (marked) glide(picked ?? shown, 0, now); return; }
    // The same stretch again (a chart kept up to date): nothing to move.
    const same = marked && marked.a === a && marked.b === b && aim === 1 && !now;
    marked = { a, b, color: s.color };
    if (same) { over(); return; }
    const home = picked ?? shown;
    const seen = home.from <= a && home.to >= b;
    picked = seen ? (picked ?? null) : home;
    glide(seen ? home : all, 1, now);
  };

  const left = () => el.getBoundingClientRect().left;
  const index = (clientX: number) => Math.round(shown.from + (Math.max(0, Math.min(W - 1, clientX - left())) / W) * (shown.to - shown.from));
  const read = (clientX: number, clientY: number | null) => {
    const i = index(clientX), k = valued(i);
    if (k == null) return;
    cross = { i: k, y: clientY == null ? null : clientY - el.getBoundingClientRect().top };
    over();
    o.onread?.(i);
  };
  const clear = () => { if (!cross) return; cross = null; over(); o.onread?.(null); };
  const measure = (i: number | null, j: number | null) => {
    if (!o.onspan) return;
    const a = i == null || j == null ? null : valued(Math.min(i, j)), b = i == null || j == null ? null : valued(Math.max(i, j));
    if (a == null || b == null || a === b) { if (measured) { measured = null; over(); } o.onspan(null); return; }
    measured = { a, b };
    over();
    o.onspan({ a: { t: g.times[a], v: value(a)! }, b: { t: g.times[b], v: value(b)! } });
  };

  // The mouse: over the plot it reads; pressed and dragged, it measures.
  let pressed: number | null = null;
  const hover = (e: PointerEvent) => { if (e.pointerType === "mouse" && pressed == null) { if (e.clientX - left() <= W) read(e.clientX, e.clientY); else clear(); } };
  const leave = (e: PointerEvent) => { if (e.pointerType === "mouse") clear(); };
  const dragged = (e: PointerEvent) => { if (pressed != null) measure(pressed, index(e.clientX)); };
  const released = () => { pressed = null; measure(null, null); window.removeEventListener("pointermove", dragged); };
  const press = (e: PointerEvent) => {
    moved = true;
    if (!o.onspan || e.pointerType !== "mouse" || e.button !== 0 || e.clientX - left() > W) return;
    e.preventDefault();
    pressed = index(e.clientX);
    window.addEventListener("pointermove", dragged);
    window.addEventListener("pointerup", released, { once: true });
  };
  // The wheel zooms about the pointer; sideways, it moves along.
  const wheel = (e: WheelEvent) => {
    e.preventDefault();
    moved = true;
    const span = shown.to - shown.from;
    if (Math.abs(e.deltaX) > Math.abs(e.deltaY)) { move({ from: shown.from + (e.deltaX / W) * span, to: shown.to + (e.deltaX / W) * span }); return; }
    const f = Math.exp(Math.max(-60, Math.min(60, e.deltaY * (e.deltaMode ? 16 : 1))) * 0.0022);
    const pivot = shown.from + (Math.max(0, Math.min(W, e.clientX - left())) / W) * span, next = Math.min(all.to, span * f);
    move({ from: pivot - ((pivot - shown.from) / span) * next, to: pivot + ((shown.to - pivot) / span) * next });
  };
  const whole = () => { moved = true; move(all); };

  let scrolling = false, start: { x: number; y: number } | null = null;
  const down = (e: TouchEvent) => {
    moved = true;
    if (e.touches.length >= 2) { e.preventDefault(); clear(); measure(index(e.touches[0].clientX), index(e.touches[1].clientX)); return; }
    scrolling = false;
    start = { x: e.touches[0].clientX, y: e.touches[0].clientY };
    read(e.touches[0].clientX, null);
  };
  const slide = (e: TouchEvent) => {
    if (e.touches.length >= 2) { e.preventDefault(); measure(index(e.touches[0].clientX), index(e.touches[1].clientX)); return; }
    if (!start || scrolling) return;
    const t = e.touches[0];
    // A swipe more up or down than along is the page's to scroll.
    if (Math.abs(t.clientY - start.y) > 8 && Math.abs(t.clientY - start.y) > Math.abs(t.clientX - start.x)) { scrolling = true; clear(); return; }
    if (e.cancelable) e.preventDefault();
    read(t.clientX, null);
  };
  const up = (e: TouchEvent) => {
    if (e.touches.length < 2) measure(null, null);
    if (e.touches.length === 0) { start = null; clear(); }
  };
  el.addEventListener("pointermove", hover);
  el.addEventListener("pointerleave", leave);
  el.addEventListener("pointerdown", press);
  el.addEventListener("wheel", wheel, { passive: false });
  el.addEventListener("dblclick", whole);
  el.addEventListener("touchstart", down, { passive: false });
  el.addEventListener("touchmove", slide, { passive: false });
  el.addEventListener("touchend", up);
  el.addEventListener("touchcancel", up);

  // Each size the chart takes shows the same window again.
  const sized = new ResizeObserver(() => {
    if (Math.round(el.clientWidth) === cw && Math.round(el.clientHeight) === ch) return;
    size(); placed = false; draw();
  });
  sized.observe(el);
  size();
  place();
  redraw();
  if (revealed < 1) {
    const began = performance.now();
    const step = (now: number) => {
      if (dead) return;
      const k = Math.min(1, (now - began) / 520);
      revealed = 1 - (1 - k) ** 3;
      draw();
      if (k < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }

  return {
    type: main.type, count: n, grid: g, main, lines: o.lines ?? [],
    /** The window shown, in slots. */
    shown: () => ({ ...shown }),
    width: () => W, height: () => H,
    x, y, at, value,
    /** The slot (fractional) at a distance from the plot's left. */
    slot: (px: number) => shown.from + (px / W) * (shown.to - shown.from),
    /** What series `k` drew (0 the chart's own, then its other lines), a slot apiece: for the end-to-end tests. */
    series: (k: number) => g.times.map((t, i) => ({ time: t / 1000, value: k ? (o.lines?.[k - 1]?.values[i] ?? null) : value(i) })),
    /** Marks the stretch between two moments (ms) as a drag over it would, in `color` when given, the
     *  rest of the plot faded; null lets it go. A stretch outside the window shown brings the whole
     *  plot into view until then. `before`: it starts from the value just before `a` (a trade's, before it
     *  was entered). `now`: at once, for a chart drawn again with its mark on. */
    spotlight,
    /** The stretch marked, in slots: for the end-to-end tests. */
    spotlit: () => marked && { a: marked.a, b: marked.b },
    /** The window someone picked (wheeled, dragged or touched to), in ms, to draw again from; the
     *  window it was given until then. */
    window: (): ZoomWindow | null => {
      if (!moved) return o.zoom ?? null;
      const own = picked ?? shown;
      if (own.to - own.from >= all.to - 1e-6) return null;
      return { from: timeAt(g, own.from), to: timeAt(g, own.to) };
    },
    destroy: () => {
      dead = true;
      cancelAnimationFrame(asked);
      cancelAnimationFrame(gliding);
      sized.disconnect();
      released();
      el.removeEventListener("pointermove", hover);
      el.removeEventListener("pointerleave", leave);
      el.removeEventListener("pointerdown", press);
      el.removeEventListener("wheel", wheel);
      el.removeEventListener("dblclick", whole);
      el.removeEventListener("touchstart", down);
      el.removeEventListener("touchmove", slide);
      el.removeEventListener("touchend", up);
      el.removeEventListener("touchcancel", up);
      base.remove(); top.remove();
    },
  };
}
