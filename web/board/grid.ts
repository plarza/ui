// Where a board's cards go: pure, so the server, the page and the tests all work it out the same.
//
// A board's cards fall upward. Given an order, each card in turn drops from the top of its columns
// until it rests on a card placed before it (stack), so there are never gaps under a card's top
// edge to nothing. Any layout is first put in order top to bottom and stacked (compact), and a
// stacked layout stacks to itself, so a layout kept is drawn as it was left.
//
// Moving or resizing a card changes only its own place in the order: of every place among the
// others, as they were when the gesture began, it takes the one that lands it nearest where it is
// held, and everything is stacked again. Every step is worked out afresh from the layout as the
// gesture began, so taking a card back to where it was puts everything back.

/** Columns across a board. */
export const COLS = 24;
/** A row's height, gap included (px). */
export const ROW = 10;
/** Cards are a whole number of STEP rows tall (50 px). */
export const STEP = 5;
/** The smallest a card can be. */
export const MIN = { w: 2, h: 10 } as const;

/** A card's cell: COLS columns across, rows of ROW px down. */
export type Rect = { x: number; y: number; w: number; h: number };
export type Layout = Record<string, Rect>;

const across = (a: { x: number; w: number }, b: { x: number; w: number }) => a.x < b.x + b.w && b.x < a.x + a.w;
export const overlaps = (a: Rect, b: Rect) => across(a, b) && a.y < b.y + b.h && b.y < a.y + a.h;
export const snap = (rows: number) => Math.round(rows / STEP) * STEP;

/** A cell made whole: on the grid, inside the columns, no smaller than MIN. */
export function whole(r: Rect): Rect {
  const w = Math.min(COLS, Math.max(MIN.w, Math.round(r.w)));
  return { x: Math.max(0, Math.min(COLS - w, Math.round(r.x))), y: Math.max(0, Math.round(r.y)), w, h: Math.max(MIN.h, snap(r.h)) };
}

/** The cards top to bottom, then left to right. */
export function reading(layout: Layout): string[] {
  return Object.keys(layout).sort((a, b) => layout[a].y - layout[b].y || layout[a].x - layout[b].x || (a < b ? -1 : 1));
}

/** Each card in `order` dropped from the top of its columns onto the cards before it. */
export function stack(order: string[], cells: Record<string, { x: number; w: number; h: number }>): Layout {
  const out: Layout = {};
  const placed: Rect[] = [];
  for (const id of order) {
    const c = cells[id];
    let y = 0;
    for (const p of placed) if (across(p, c)) y = Math.max(y, p.y + p.h);
    placed.push((out[id] = { x: c.x, y, w: c.w, h: c.h }));
  }
  return out;
}

/** Any layout, whole and fallen: in order top to bottom, stacked. */
export function compact(layout: Layout): Layout {
  const cells: Layout = {};
  for (const [id, r] of Object.entries(layout)) cells[id] = whole(r);
  return stack(reading(cells), cells);
}

/** How far, in rows, a better place must beat the card's place a step ago before it moves there,
 *  so a card held halfway between two places doesn't flicker between them. */
const SLACK = 2;

/** `start` with the card `id` given a new x, w and h and put back into the order wherever it lands
 *  nearest `y` rows down; the others keep their order, so a card it doesn't reach never moves
 *  ahead of one it was under. Of places as near, the one it had a step ago (`was`), else the
 *  nearest its own. Returns the place too, for the next step. */
function place(start: Layout, id: string, cell: { x: number; w: number; h: number }, y: number, was?: number): { layout: Layout; at: number } {
  const order = reading(start);
  const own = order.indexOf(id);
  const others = order.filter((k) => k !== id);
  const cells = { ...start, [id]: cell };
  let best: { layout: Layout; at: number; off: number } | null = null;
  let kept: { layout: Layout; at: number; off: number } | null = null;
  for (let at = 0; at <= others.length; at++) {
    const layout = stack([...others.slice(0, at), id, ...others.slice(at)], cells);
    const t = { layout, at, off: Math.abs(layout[id].y - y) };
    if (at === was) kept = t;
    if (!best || t.off < best.off || (t.off === best.off && Math.abs(at - own) < Math.abs(best.at - own))) best = t;
  }
  const pick = kept && kept.off - best!.off < SLACK ? kept : best!;
  return { layout: pick.layout, at: pick.at };
}

/** Moving the card `id` of the stacked layout `start` so its top left corner is at column `x` and
 *  `top` rows down (any fraction): it lands in whichever place among the others is nearest where
 *  it is held. `was`, its place a step ago, holds until another is well nearer. */
export function move(start: Layout, id: string, x: number, top: number, was?: number): { layout: Layout; at: number } {
  const s = start[id];
  return place(start, id, { x: Math.max(0, Math.min(COLS - s.w, Math.round(x))), w: s.w, h: s.h }, top, was);
}

/** Resizing the card `id` of the stacked layout `start` to `cell` (its x, w and h): it stays as
 *  near its own top as it can, and what it now reaches goes under it. */
export function resize(start: Layout, id: string, cell: { x: number; w: number; h: number }): Layout {
  return place(start, id, cell, start[id].y).layout;
}

/** The same layout, to the cell. */
export function same(a: Layout, b: Layout): boolean {
  const ka = Object.keys(a);
  if (ka.length !== Object.keys(b).length) return false;
  return ka.every((k) => b[k] && a[k].x === b[k].x && a[k].y === b[k].y && a[k].w === b[k].w && a[k].h === b[k].h);
}
