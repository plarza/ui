// The board's grid: cards fall upward, and moving or resizing one rearranges the rest predictably.
import { expect, test } from "bun:test";
import { COLS, compact, move, overlaps, resize, same, type Layout } from "../web/board/grid";

const cells = (o: Record<string, [number, number, number, number]>): Layout =>
  Object.fromEntries(Object.entries(o).map(([k, [x, y, w, h]]) => [k, { x, y, w, h }]));

// A page of twenty cards as one was left after much arranging: holes under several of them.
const left = cells({
  flow: [0, 205, 9, 40], news: [18, 0, 6, 105], server: [6, 510, 6, 45], account: [0, 0, 7, 55], "by-hour": [12, 165, 12, 40],
  "on-pace": [13, 600, 6, 30], trading: [7, 90, 5, 25], forecast: [0, 385, 12, 45], decisions: [12, 60, 6, 105], "live-logs": [12, 425, 12, 45],
  cumulative: [16, 300, 8, 40], "open-trades": [0, 115, 12, 50], "pl-calendar": [9, 470, 7, 40], "claude-usage": [0, 555, 12, 45],
  "closed-trades": [0, 165, 12, 40], "news-by-source": [0, 340, 12, 45], "open-positions": [7, 60, 5, 30], "p-l-by-category": [12, 510, 12, 90],
  "p-l-by-news-type": [12, 340, 12, 45], "pipeline-latency": [0, 430, 6, 45],
});

function sound(l: Layout, from: Layout) {
  const ids = Object.keys(l);
  expect(ids.sort()).toEqual(Object.keys(from).sort());
  for (const [i, a] of ids.entries()) {
    expect(a in from).toBe(true);
    const r = l[a];
    expect(r.x).toBeGreaterThanOrEqual(0);
    expect(r.x + r.w).toBeLessThanOrEqual(COLS);
    expect(r.y).toBeGreaterThanOrEqual(0);
    expect([r.w, r.h]).toEqual([from[a].w, from[a].h]);
    for (const b of ids.slice(i + 1)) expect(overlaps(r, l[b])).toBe(false);
  }
  // Fallen: stacking it again changes nothing.
  expect(same(compact(l), l)).toBe(true);
}

test("a layout falls into place, no card overlapping another or resting on nothing", () => {
  const l = compact(left);
  sound(l, left);
  expect(l.decisions.y).toBe(0);
  expect(l["open-positions"].y).toBe(0);
  expect(same(compact(l), l)).toBe(true);
});

test("a card picked up and not moved leaves everything as it was", () => {
  const l = compact(left);
  for (const [id, r] of Object.entries(l)) expect(same(move(l, id, r.x, r.y).layout, l)).toBe(true);
});

test("a card resized to its own size leaves everything as it was", () => {
  const l = compact(left);
  for (const [id, r] of Object.entries(l)) expect(same(resize(l, id, r), l)).toBe(true);
});

test("in a column, a card changes places with the one below once that place is nearer where it is held", () => {
  const l = cells({ a: [0, 0, 24, 50], b: [0, 50, 24, 100], c: [0, 150, 24, 20] });
  // Held 49 rows down: nearer its own place (0) than the one under b (100).
  expect(same(move(l, "a", 0, 49).layout, l)).toBe(true);
  const past = move(l, "a", 0, 53);
  expect([past.layout.b.y, past.layout.a.y, past.layout.c.y]).toEqual([0, 100, 150]);
  // Nearer the place under c (120) than under b (100).
  const end = move(l, "a", 0, 113, past.at).layout;
  expect([end.b.y, end.c.y, end.a.y]).toEqual([0, 100, 120]);
});

test("in a column, a card changes places with the one above once that place is nearer where it is held", () => {
  const l = cells({ a: [0, 0, 24, 100], b: [0, 100, 24, 20] });
  expect(same(move(l, "b", 0, 52).layout, l)).toBe(true);
  const up = move(l, "b", 0, 48).layout;
  expect([up.b.y, up.a.y]).toEqual([0, 20]);
});

test("held halfway between two places, the card keeps the one it had until another is well nearer", () => {
  const l = cells({ a: [0, 0, 24, 50], b: [0, 50, 24, 100] });
  const past = move(l, "a", 0, 53);
  expect(past.layout.a.y).toBe(100);
  const held = move(l, "a", 0, 49.5, past.at);
  expect(held.layout.a.y).toBe(100);
  expect(same(move(l, "a", 0, 47, held.at).layout, l)).toBe(true);
});

test("a tall card held over the middle of the page lands as near there as the others allow, not under all it overlaps", () => {
  const l = cells({ account: [0, 0, 7, 55], open: [7, 0, 5, 25], trading: [7, 25, 5, 30], decisions: [12, 0, 6, 105], trades: [0, 55, 12, 50] });
  // Held at column 8, 46 rows down: it can rest on open (25) or under decisions (105); 25 is nearer.
  const r = move(l, "account", 8, 46).layout;
  expect(r.account).toEqual({ x: 8, y: 25, w: 7, h: 55 });
  expect([r.decisions.y, r.trading.y]).toEqual([80, 80]);
});

test("a card taken across onto another goes above it, the other and what rests on it pushed down", () => {
  const l = cells({ a: [0, 0, 12, 50], b: [12, 0, 12, 60], c: [12, 60, 12, 40], d: [0, 50, 12, 30] });
  const r = move(l, "a", 12, 0).layout;
  expect(r.a).toEqual({ x: 12, y: 0, w: 12, h: 50 });
  expect([r.b.y, r.c.y]).toEqual([50, 110]);
  // What was under it rises into the room it left.
  expect(r.d.y).toBe(0);
});

test("a card taken anywhere and back again leaves everything as it was", () => {
  const l = compact(left);
  for (const id of Object.keys(l)) {
    const s = l[id];
    let was: number | undefined;
    for (const [x, y] of [[s.x + 5, s.y + 37], [0, 0], [COLS, 300], [s.x - 3, s.y + 120], [s.x, s.y + 20], [s.x, s.y]]) {
      const r = move(l, id, x, y, was);
      sound(r.layout, l);
      was = r.at;
    }
    expect(same(move(l, id, s.x, s.y, was).layout, l)).toBe(true);
  }
});

test("wherever a card is taken or however it is resized, no two cards overlap and none rests on nothing", () => {
  let seed = 7;
  const rand = () => ((seed = (seed * 1103515245 + 12345) % 2 ** 31) / 2 ** 31);
  for (let n = 0; n < 300; n++) {
    const raw: Layout = {};
    for (let i = 0; i < 3 + Math.floor(rand() * 15); i++) {
      const w = 2 + Math.floor(rand() * 22);
      raw[`c${i}`] = { x: Math.floor(rand() * (COLS - w + 1)), y: Math.floor(rand() * 400), w, h: 10 + 5 * Math.floor(rand() * 20) };
    }
    const l = compact(raw);
    sound(l, l);
    const ids = Object.keys(l);
    const id = ids[Math.floor(rand() * ids.length)];
    sound(move(l, id, rand() * COLS, rand() * 500).layout, l);
    const w = 2 + Math.floor(rand() * 22), x = Math.floor(rand() * (COLS - w + 1)), h = 10 + 5 * Math.floor(rand() * 20);
    const r = resize(l, id, { x, w, h });
    expect(r[id]).toMatchObject({ x, w, h });
    for (const [i, a] of ids.entries()) for (const b of ids.slice(i + 1)) expect(overlaps(r[a], r[b])).toBe(false);
    expect(same(compact(r), r)).toBe(true);
  }
});

test("a card widened over its neighbours stays as near its place as it can, what it reaches going under it", () => {
  const l = cells({ a: [0, 0, 7, 55], p: [7, 0, 5, 25], t: [7, 25, 5, 30] });
  // Under a it would drop to 55; over both it rises to 0, the nearer.
  const r = resize(l, "t", { x: 0, w: 12, h: 30 });
  expect(r.t).toEqual({ x: 0, y: 0, w: 12, h: 30 });
  expect([r.a.y, r.p.y]).toEqual([30, 30]);
});

test("a card made taller pushes down what is under it, and shorter lets it rise", () => {
  const l = cells({ a: [0, 0, 12, 50], b: [0, 50, 24, 20] });
  expect(resize(l, "a", { x: 0, w: 12, h: 80 }).b.y).toBe(80);
  expect(resize(l, "a", { x: 0, w: 12, h: 20 }).b.y).toBe(20);
});
