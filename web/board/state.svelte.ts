// A board: a page's cards on a grid of COLS columns and ROW-pixel rows, as the account arranged
// them (a preset by name, or cells of its own, kept by the app's LayoutStore) or as the page's default preset
// has them. The grid is CSS's: each card sits in its cell by grid-area, so the browser lays them
// out at any width; only a card being moved or resized is placed by hand, under the pointer, while
// the cell it will land on shows behind it and the cards in its way move down.
//
// Narrower than WIDE, a board is a single column in the page's own order.
import { getContext, setContext, untrack } from "svelte";

/** Columns across a board. */
export const COLS = 24;
/** A card's cell: COLS columns across, rows of ROW px down. */
export type Rect = { x: number; y: number; w: number; h: number };
export type Layout = Record<string, Rect>;
/** A card on a board that draws its cards from a library: which kind it is, and its settings
 *  (the host it shows, say). Several cards may be of one kind, each with settings of its own. */
export type Item = { kind: string; config?: Record<string, string> };
export type Items = Record<string, Item>;
/** A board's layout: a preset by name, followed as presets are refined, or cells of the account's
 *  own (and, on a board with a library, the cards the account picked). */
export type BoardLayout = { preset: string } | { cards: Layout; items?: Items };
/** One kind of card a board's library offers. `size` is where a new one starts, [w, h] in cells;
 *  each of `options` is a setting asked for when one is added (pick a host, say). */
export type Kind = {
  kind: string; title: string; about?: string; group?: string; size: [w: number, h: number];
  options?: { key: string; label: string; choices: { value: string; label: string }[] }[];
};
/** Where the app keeps each page's layout for the account. `get` is read reactively, so it
 *  answers from the app's own state; `keep` resolves once the layout is kept (null forgets it). */
export type LayoutStore = { get(page: string): BoardLayout | undefined; keep(page: string, layout: BoardLayout | null): Promise<void> };
/** A row's height, gap included. Cards snap to STEP_Y rows (50 px) and single columns. */
export const ROW = 10;
const STEP_Y = 5;
const MIN = { w: 2, h: 10 };
export const WIDE = "(min-width: 1000px)";
/** A preset's cells: [x, y, w, h], and on a board with a library, the card's settings. A card's id
 *  is its kind, or its kind and a name after a colon for a second of a kind ("host:azalab-1"). */
export type Cell = [x: number, y: number, w: number, h: number] | [x: number, y: number, w: number, h: number, config: Record<string, string>];
export type Presets = Record<string, Record<string, Cell>>;

const snapY = (v: number) => Math.round(v / STEP_Y) * STEP_Y;
const onGrid = (r: Rect): Rect => {
  const w = Math.min(COLS, Math.max(MIN.w, Math.round(r.w))), h = Math.max(MIN.h, snapY(r.h));
  return { x: Math.max(0, Math.min(COLS - w, Math.round(r.x))), y: Math.max(0, snapY(r.y)), w, h };
};
const hit = (a: Rect, b: Rect) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
const byPlace = (l: Layout) => (a: string, b: string) => l[a].y - l[b].y || l[a].x - l[b].x;

/** No two cards overlapping, nothing moved that needn't be: top to bottom, a card landing on one
 *  already placed goes just below it. `fixed` (the card in hand) is placed first and stays. With
 *  `up`, every card also rises as far as it fits (for a preset). */
export function settle(layout: Layout, fixed?: string, up = false): Layout {
  const out: Layout = {};
  const placed: Rect[] = [];
  if (fixed && layout[fixed]) placed.push((out[fixed] = onGrid(layout[fixed])));
  for (const k of Object.keys(layout).filter((k) => k !== fixed).sort(byPlace(layout))) {
    const r = { ...onGrid(layout[k]), ...(up ? { y: 0 } : {}) };
    for (let over = placed.filter((p) => hit(p, r)); over.length; over = placed.filter((p) => hit(p, r))) r.y = Math.max(...over.map((p) => p.y + p.h));
    placed.push((out[k] = r));
  }
  return out;
}

type Gesture = { id: string; edge: string; from: Rect; start: Layout; x0: number; y0: number; dx: number; dy: number };

export class Board {
  readonly page: string;
  readonly presets: Presets;
  readonly fallback: string;
  readonly store: LayoutStore;
  /** The kinds of card this board offers, or null for a board of the page's own cards. Kept up
   *  to date by the page, as a kind's choices may come from what it knows (its hosts, say). */
  library = $state<Kind[] | null>(null);
  /** Whether the library is open, to add a card from. */
  adding = $state(false);
  el: HTMLElement | null = null;
  width = $state(0);
  wide = $state(false);
  editing = $state(false);
  saving = $state(false);
  failed = $state("");
  confirming = $state<string | null>(null);
  draft = $state<Layout | null>(null);
  /** The cards picked, while a board with a library is edited. */
  draftItems = $state<Items | null>(null);
  gesture = $state<Gesture | null>(null);
  ids = $state<string[]>([]);
  /** The preset the draft started from, while it is left as it is. */
  private basePreset = $state<string | null>(null);
  private base = $state<Layout | null>(null);
  private baseItems = $state<Items | null>(null);
  private stop: (() => void) | null = null;

  constructor(page: string, presets: Presets, fallback: string, store: LayoutStore, library: Kind[] | null = null) {
    this.store = store;
    this.library = library;
    this.page = page;
    this.presets = presets;
    this.fallback = fallback;
  }

  get names() { return Object.keys(this.presets); }
  /** Changed by hand since it was a preset: only then does choosing another ask first. */
  get edited() {
    const key = (l: object | null) => JSON.stringify(Object.entries(l ?? {}).sort(([a], [b]) => a.localeCompare(b)));
    return !this.base || key(this.draft) !== key(this.base) || key(this.draftItems) !== key(this.baseItems);
  }
  /** A preset's cards, by id. */
  presetItems(name: string): Items {
    const out: Items = {};
    for (const [id, c] of Object.entries(this.presets[name] ?? {})) out[id] = { kind: id.split(":")[0], ...(c[4] ? { config: c[4] } : {}) };
    return out;
  }
  /** On a board with a library, the cards on it: the draft's while editing, else the account's, or
   *  its preset's. Each is drawn by the page from its kind and settings. */
  readonly items = $derived.by((): Items => {
    if (this.draftItems) return this.draftItems;
    const chosen = this.store.get(this.page);
    if (chosen && "cards" in chosen) return chosen.items ?? Object.fromEntries(Object.keys(chosen.cards).map((id) => [id, { kind: id.split(":")[0] }]));
    return this.presetItems(this.current ?? this.fallback);
  });
  /** The preset in use, or null for cells of the account's own. */
  get current(): string | null {
    if (this.editing) return this.edited ? null : this.basePreset;
    const chosen = this.store.get(this.page);
    if (chosen && "cards" in chosen) return null;
    const name = chosen?.preset ?? this.fallback;
    return this.presets[name] ? name : this.fallback;
  }
  /** A preset's cells for the cards on the page, any it doesn't name full width along the bottom. */
  preset(name: string): Layout {
    const p = this.presets[name] ?? {};
    const out: Layout = {};
    let bottom = Math.max(0, ...Object.values(p).map(([, y, , h]) => y + h));
    for (const id of this.library ? Object.keys(p) : this.ids) {
      const c = p[id];
      if (c) out[id] = { x: c[0], y: c[1], w: c[2], h: c[3] };
      else { out[id] = { x: 0, y: bottom, w: COLS, h: 40 }; bottom += 40; }
    }
    return settle(out, undefined, true);
  }
  /** Every card's cell: the draft while editing, else the account's. */
  readonly layout = $derived.by((): Layout => {
    const chosen = this.store.get(this.page);
    const base = this.draft ?? (chosen && "cards" in chosen ? chosen.cards : this.preset(this.current ?? this.fallback));
    const out: Layout = {};
    const ids = this.library ? Object.keys(this.items) : this.ids;
    let bottom = Math.max(0, ...ids.filter((k) => base[k]).map((k) => base[k].y + base[k].h));
    for (const id of ids) {
      if (base[id]) out[id] = base[id];
      else { out[id] = { x: 0, y: bottom, w: COLS, h: 40 }; bottom += 40; }
    }
    return out;
  });
  /** Rows the board takes; while editing, room below the last card to drag one into. */
  readonly rows = $derived.by(() => {
    return Math.max(0, ...Object.values(this.layout).map((r) => r.y + r.h)) + (this.editing ? 30 : 0);
  });
  private get gaps() {
    const s = this.el ? getComputedStyle(this.el) : null;
    return { x: parseFloat(s?.columnGap ?? "8") || 0, y: parseFloat(s?.rowGap ?? "8") || 0 };
  }
  /** A cell in the board's pixels. */
  box(r: Rect) {
    const g = this.gaps, col = (this.width + g.x) / COLS;
    return { left: r.x * col, top: r.y * ROW, width: r.w * col - g.x, height: r.h * ROW - g.y };
  }
  /** Where the card in hand is drawn, following the pointer, never past the board's edges. */
  held(id: string) {
    const g = this.gesture;
    if (!g || g.id !== id) return null;
    const b = this.box(g.from), min = this.box({ x: 0, y: 0, ...MIN });
    let l = b.left, t = b.top, r = b.left + b.width, btm = b.top + b.height;
    const e = g.edge === "move" ? "" : g.edge;
    if (g.edge === "move") { l += g.dx; r += g.dx; t += g.dy; btm += g.dy; }
    if (e.includes("w")) l = Math.min(r - min.width, l + g.dx);
    if (e.includes("e")) r = Math.max(l + min.width, r + g.dx);
    if (e.includes("n")) t = Math.min(btm - min.height, t + g.dy);
    if (e.includes("s")) btm = Math.max(t + min.height, btm + g.dy);
    if (g.edge === "move") { const shift = Math.max(0, -l) - Math.max(0, r - this.width); l += shift; r += shift; if (t < 0) { btm -= t; t = 0; } }
    l = Math.max(0, l); r = Math.min(this.width, r); t = Math.max(0, t);
    return { left: l, top: t, width: r - l, height: btm - t };
  }

  register(id: string) {
    untrack(() => { if (!this.ids.includes(id)) this.ids = [...this.ids, id]; });
    return () => untrack(() => (this.ids = this.ids.filter((k) => k !== id)));
  }

  edit() {
    this.failed = "";
    this.confirming = null;
    const preset = this.current;
    this.draft = settle(this.layout);
    if (this.library) this.draftItems = structuredClone($state.snapshot(this.items) as Items);
    this.base = preset ? this.draft : null;
    this.baseItems = preset ? this.draftItems : null;
    this.basePreset = preset;
    this.editing = true;
  }
  choose(name: string) {
    if (this.edited) { this.confirming = name; return; }
    if (name === "reset") void this.reset(); else this.apply(name);
  }
  apply(name: string) {
    this.confirming = null;
    this.draft = this.preset(name);
    if (this.library) this.draftItems = this.presetItems(name);
    this.base = this.draft;
    this.baseItems = this.draftItems;
    this.basePreset = name;
  }
  cancel() {
    this.stop?.();
    this.confirming = null;
    this.editing = false;
    this.adding = false;
    this.draft = null;
    this.draftItems = null;
    this.gesture = null;
    this.failed = "";
  }
  /** Keeps the draft: by the preset's name while it is left as it is, else its cells. */
  async save() {
    if (!this.draft) return this.cancel();
    const cards = $state.snapshot(this.layout) as Layout;
    const own: BoardLayout = this.library ? { cards, items: $state.snapshot(this.items) as Items } : { cards };
    await this.keeping(() => this.store.keep(this.page, !this.edited && this.basePreset ? { preset: this.basePreset } : own), "save");
  }
  /** Adds a card of a kind from the library, with its settings, along the bottom, and opens the
   *  board for editing if it isn't, so it can be placed and kept. */
  add(kind: string, config?: Record<string, string>) {
    const k = this.library?.find((x) => x.kind === kind);
    if (!k) return;
    if (!this.editing) this.edit();
    const items = this.draftItems ?? {};
    const slug = (v: string) => v.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
    let id = config && Object.keys(config).length ? `${kind}:${Object.values(config).map(slug).join("-")}` : kind;
    for (let n = 2; items[id]; n++) id = `${id.replace(/~\d+$/, "")}~${n}`;
    const layout = this.draft ?? {};
    const bottom = Math.max(0, ...Object.values(layout).map((r) => r.y + r.h));
    this.draftItems = { ...items, [id]: { kind, ...(config ? { config } : {}) } };
    this.draft = settle({ ...layout, [id]: { x: 0, y: bottom, w: k.size[0], h: k.size[1] } });
    this.adding = false;
    requestAnimationFrame(() => this.el?.querySelector(`[data-card="${CSS.escape(id)}"]`)?.scrollIntoView({ behavior: "smooth", block: "center" }));
  }
  /** Takes a card off a board with a library. */
  remove(id: string) {
    if (!this.draftItems || !this.draft) return;
    const { [id]: _, ...items } = this.draftItems;
    const { [id]: __, ...layout } = this.draft;
    this.draftItems = items;
    this.draft = layout;
  }
  /** Back to the page's own layout. */
  async reset() {
    await this.keeping(() => this.store.keep(this.page, null), "reset");
  }
  private async keeping(act: () => Promise<void>, what: string) {
    this.saving = true;
    this.failed = "";
    try { await act(); this.cancel(); }
    catch (e) { this.failed = `Couldn't ${what}: ${(e as Error).message}`; }
    finally { this.saving = false; }
  }

  /** Moves (`edge` "move") or resizes (n, s, e, w and the corners) a card with the pointer. The
   *  page scrolls near the top or bottom of the screen; Escape puts everything back. */
  grab(id: string, edge: string, e: PointerEvent) {
    if (!this.editing || e.button !== 0 || this.gesture) return;
    e.preventDefault();
    e.stopPropagation();
    const start = $state.snapshot(this.layout) as Layout;
    const target = e.currentTarget as HTMLElement;
    target.setPointerCapture?.(e.pointerId);
    let client = { x: e.clientX, y: e.clientY };
    this.gesture = { id, edge, from: start[id], start, x0: e.clientX + scrollX, y0: e.clientY + scrollY, dx: 0, dy: 0 };
    const update = () => {
      const g = this.gesture;
      if (!g) return;
      g.dx = client.x + scrollX - g.x0;
      g.dy = client.y + scrollY - g.y0;
      this.draft = this.snap(g);
    };
    let frame = 0;
    const scroll = () => {
      const zone = 70, y = client.y, h = innerHeight;
      const speed = y < zone ? -(zone - y) / 3 : y > h - zone ? (y - (h - zone)) / 3 : 0;
      if (speed) { scrollBy(0, speed); update(); }
      frame = requestAnimationFrame(scroll);
    };
    frame = requestAnimationFrame(scroll);
    const move = (m: PointerEvent) => { client = { x: m.clientX, y: m.clientY }; update(); };
    const key = (k: KeyboardEvent) => { if (k.key === "Escape") { k.stopImmediatePropagation(); this.draft = start; finish(); } };
    const selection = document.body.style.userSelect;
    document.body.style.userSelect = "none";
    const finish = () => {
      cancelAnimationFrame(frame);
      target.removeEventListener("pointermove", move);
      target.removeEventListener("pointerup", finish);
      target.removeEventListener("pointercancel", finish);
      window.removeEventListener("keydown", key, true);
      document.body.style.userSelect = selection;
      this.gesture = null;
      this.stop = null;
    };
    this.stop = finish;
    target.addEventListener("pointermove", move);
    target.addEventListener("pointerup", finish);
    target.addEventListener("pointercancel", finish);
    window.addEventListener("keydown", key, true);
  }
  private snap(g: Gesture): Layout {
    const b = this.held(g.id)!, gap = this.gaps, col = (this.width + gap.x) / COLS;
    const x = Math.round(b.left / col), right = Math.round((b.left + b.width + gap.x) / col);
    const y = snapY(b.top / ROW), bottom = snapY((b.top + b.height + gap.y) / ROW);
    return settle({ ...g.start, [g.id]: onGrid({ x, y, w: right - x, h: bottom - y }) }, g.id);
  }
}

/** The board on screen, for the app's Edit button. */
export const editor = $state<{ board: Board | null }>({ board: null });

const KEY = Symbol("board");
export const provideBoard = (b: Board | null) => setContext(KEY, b);
export const useBoard = () => getContext<Board | null | undefined>(KEY) ?? null;
