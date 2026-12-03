// What the time axis is told by the app (configureAxis): the zone its times are read in, and
// the market's sessions to shade, if it has any.
export const axis: { zone: () => string; sessions: (from: number, to: number) => [number, number][] } = {
  zone: () => Intl.DateTimeFormat().resolvedOptions().timeZone,
  sessions: () => [],
};
/** Tells every chart the zone to read times in, read each time a chart draws, and the market's
 *  sessions to shade where a chart asks for its hours. */
export function configureAxis(o: Partial<typeof axis>) { Object.assign(axis, o); }

// The zone's wall clock at a moment, as if it were UTC (ms), and back.
const clocks = new Map<string, Intl.DateTimeFormat>();
const wall = (t: number) => {
  const tz = axis.zone();
  let f = clocks.get(tz);
  if (!f) clocks.set(tz, (f = new Intl.DateTimeFormat("en-US", { timeZone: tz, hourCycle: "h23", year: "numeric", month: "numeric", day: "numeric", hour: "numeric", minute: "numeric" })));
  const p = Object.fromEntries(f.formatToParts(t).map((x) => [x.type, x.value]));
  return Date.UTC(+p.year, +p.month - 1, +p.day, +p.hour % 24, +p.minute);
};
const unwall = (w: number) => { const t = w - (wall(w) - w); return w - (wall(t) - t); };
const DAY = 86_400_000;
// A mark every so often, the finest that leaves each name room (MARK px); every one below a day
// divides a day, so marks land on the zone's round times and on its midnight.
const EVERY = [1, 2, 5, 10, 15, 30, 60, 120, 180, 360, 720, 1440, 2880, 10080, 20160].map((m) => m * 60_000);
const MARK = 64;

type Position = (time: number) => number | null;

/** Time marks from `t0` to `t1` across `width` px; `span`: the time the plot shows when it leaves
 *  some out (a weekend), which sets how close the marks come. */
export function timeMarks(t0: number, t1: number, width: number, at: Position, span = t1 - t0) {
  const every = EVERY.find((e) => (span / e) * MARK <= width) ?? EVERY.at(-1)!;
  let w = Math.ceil(wall(t0) / Math.min(every, DAY)) * Math.min(every, DAY);
  // Marks a few days apart start on a round day: a week's on a Monday.
  const days = every / DAY;
  if (days > 1) while (((w / DAY + (days % 7 === 0 ? 3 : 0)) % days) !== 0) w += DAY;
  const marks: { x: number; text: string; midnight: boolean }[] = [];
  let right = -Infinity;
  for (let n = 0; n < 2000; n++, w += every) {
    const t = unwall(w);
    if (t > t1) break;
    const x = at(t);
    if (x == null) continue;
    const d = new Date(w), midnight = w % DAY === 0;
    const text = midnight ? d.toLocaleString("en-US", { timeZone: "UTC", month: "short", day: "numeric" })
      : `${String(d.getUTCHours()).padStart(2, "0")}:${String(d.getUTCMinutes()).padStart(2, "0")}`;
    // A name whose half-width (about 3.5 px a character) would cross an edge is left off.
    const half = text.length * 3.5;
    // So is one that would touch the name before it (weeks on a narrow plot).
    if (x - half < 0 || x + half > width || x - half < right + 8) continue;
    right = x + half;
    marks.push({ x, text, midnight });
  }
  return marks;
}

export function sessionBands(from: number, to: number, width: number, at: Position) {
  // Zoomed out so far that a session is a sliver (months on one plot), it would only stripe it: none.
  const all = axis.sessions(from, to);
  const wide = all.some(([o, e]) => (at(e) ?? 0) - (at(o) ?? 0) >= 8);
  if (!wide) return [];
  return all.flatMap(([open, close]) => {
    const left = Math.max(0, at(open) ?? 0);
    const right = Math.min(width, at(close) ?? width);
    return right - left >= 1 ? [{ left, width: right - left }] : [];
  });
}
