// A board: a page's cards on a grid of COLS columns and ROW-pixel rows (grid.ts), as the account
// arranged them (a preset by name, or cells of its own, kept by the app's LayoutStore) or as the
// page's default preset has them. Cards fall upward, so there is never a gap under one.
//
// Each card is placed by CSS alone, from its cell in custom properties: the server draws every card
// where it ends up, at any width, with nothing measured. Narrower than WIDE, a board is a single
// column in the page's own order.
//
// Arranging: a card in hand follows the pointer to the pixel, over the spot it will land on; the
// others glide (CSS transitions) to where the layout, worked out afresh from the layout as the
// gesture began, puts them. Let go, the card glides into its spot.
import { getContext, setContext, untrack } from "svelte";
import { COLS, MIN, ROW, STEP, compact, move, resize, same, snap, type Layout, type Rect } from "./grid.ts";

export { COLS, ROW };
export type { Layout, Rect };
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
export const WIDE = "(min-width: 1000px)";
/** A preset's cells: [x, y, w, h], and on a board with a library, the card's settings. A card's id
 *  is its kind, or its kind and a name after a colon for a second of a kind ("host:azalab-1"). */
export type Cell = [x: number, y: number, w: number, h: number] | [x: number, y: number, w: number, h: number, config: Record<string, string>];
export type Presets = Record<string, Record<string, Cell>>;
/** The edges a card is resized by: under gravity its top is wherever it falls, so not the top. */
export const EDGES = ["e", "w", "s", "se", "sw"] as const;
export type Edge = "move" | (typeof EDGES)[number];
/** A box on the board, in px from its top left corner. */
export type Box = { left: number; top: number; width: number; height: number };

const BROWSER = typeof window !== "undefined";
/** Rows of room under the last card while arranging, to take one to the bottom. */
const ROOM = 20;
/** A grid line the pointer has a card's edge on holds until the pointer is this far past the
 *  midpoint to the next (in steps), so an edge on a midpoint doesn't flicker between two lines. */
const HOLD = 0.65;
const hold = (v: number, held: number, step: number) => (Math.abs(v - held) < step * HOLD ? held : Math.round(v / step) * step);

type Gesture = {
  id: string; edge: Edge; start: Layout; from: Rect;
  /** Where the pointer went down, in the page (px, scroll included). */
  x0: number; y0: number;
  /** The card in hand where the pointer has it, on the board (px). */
  box: Box;
  /** The cell its edges are on, as the pointer is now. */
  aim: { x: number; w: number; h: number };
  /** Its place in the order a step ago (move). */
  at?: number;
  /** The board's measures as the gesture began. */
  col: number; gx: number; gy: number; inner: number;
};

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
  /** At least WIDE across: a grid, not a single column. The server can't know and draws the grid
   *  (CSS shows a phone the single column anyway); the browser goes by the screen. */
  wide = $state(BROWSER ? matchMedia(WIDE).matches : true);
  /** Every card the page has is on it: until then, a card in the layout not yet drawn is held
   *  open by its outline (Board's `ready`). */
  ready = $state(true);
  editing = $state(false);
  saving = $state(false);
  failed = $state("");
  confirming = $state<string | null>(null);
  draft = $state<Layout | null>(null);
  /** The cards picked, while a board with a library is edited. */
  draftItems = $state<Items | null>(null);
  gesture = $state<Gesture | null>(null);
  /** The card just let go, while it glides into its spot. */
  landing = $state<string | null>(null);
  /** The cards on the page, as each says it is. */
  ids = $state<string[]>([]);
  /** The preset the draft started from, while it is left as it is. */
  private basePreset = $state<string | null>(null);
  private base = $state<Layout | null>(null);
  private baseItems = $state<Items | null>(null);
  private stop: ((drop: boolean) => void) | null = null;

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
  get items(): Items { return BROWSER ? this.#items : this.itemsNow(); }
  readonly #items = $derived.by(() => this.itemsNow());
  private itemsNow(): Items {
    if (this.draftItems) return this.draftItems;
    const chosen = this.store.get(this.page);
    if (chosen && "cards" in chosen) return chosen.items ?? Object.fromEntries(Object.keys(chosen.cards).map((id) => [id, { kind: id.split(":")[0] }]));
    return this.presetItems(this.current ?? this.fallback);
  }
  /** The preset in use, or null for cells of the account's own. */
  get current(): string | null {
    if (this.editing) return this.edited ? null : this.basePreset;
    const chosen = this.store.get(this.page);
    if (chosen && "cards" in chosen) return null;
    const name = chosen?.preset ?? this.fallback;
    return this.presets[name] ? name : this.fallback;
  }
  /** The cards there are: a library's picked, or the page's own, those not yet drawn included
   *  until the page is ready. */
  private present(base: Layout): string[] {
    if (this.library) return Object.keys(this.items);
    return this.ready ? this.ids : [...new Set([...Object.keys(base), ...this.ids])];
  }
  /** `base`'s cells for the cards there are, any it doesn't name full width along the bottom,
   *  fallen into place. */
  private fit(base: Layout): Layout {
    const out: Layout = {};
    let bottom = Math.max(0, ...Object.values(base).map((r) => r.y + r.h));
    for (const id of this.present(base)) {
      if (base[id]) out[id] = base[id];
      else { out[id] = { x: 0, y: bottom, w: COLS, h: 40 }; bottom += 40; }
    }
    return compact(out);
  }
  /** A preset's cells. */
  preset(name: string): Layout {
    const out: Layout = {};
    for (const [id, c] of Object.entries(this.presets[name] ?? {})) out[id] = { x: c[0], y: c[1], w: c[2], h: c[3] };
    return this.fit(out);
  }
  /** Every card's cell: the draft while editing, else the account's. */
  get layout(): Layout { return BROWSER ? this.#layout : this.layoutNow(); }
  // On the server a $derived is worked out once, at its first read, before every card has said it
  // is on the page; there the layout is worked out at each read instead.
  readonly #layout = $derived.by(() => this.layoutNow());
  private layoutNow(): Layout {
    if (this.draft) return this.draft;
    const chosen = this.store.get(this.page);
    if (chosen && "cards" in chosen) return this.fit(chosen.cards);
    return this.preset(this.current ?? this.fallback);
  }
  /** Rows the board takes: to the bottom of its cards and the card in hand, and while arranging,
   *  room under them. Never less, mid-gesture, than as it began, so the page doesn't shrink under
   *  the pointer. */
  get rows() {
    const bottom = (l: Layout) => Math.max(0, ...Object.values(l).map((r) => r.y + r.h));
    const g = this.gesture;
    let rows = bottom(this.layout);
    if (g) rows = Math.max(rows, bottom(g.start), Math.ceil((g.box.top + g.box.height) / ROW));
    return rows + (this.editing ? ROOM : 0);
  }
  /** The card in hand, where the pointer has it (px), or null. */
  held(id: string): Box | null {
    const g = this.gesture;
    return g && g.id === id ? g.box : null;
  }

  /** A card on the page. Called as it is made, so the server draws it in its cell too. */
  register(id: string) {
    untrack(() => { if (!this.ids.includes(id)) this.ids = [...this.ids, id]; });
    return () => untrack(() => (this.ids = this.ids.filter((k) => k !== id)));
  }

  edit() {
    this.failed = "";
    this.confirming = null;
    const preset = this.current;
    this.draft = compact($state.snapshot(this.layout) as Layout);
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
    if (this.library) this.draftItems = this.presetItems(name);
    this.draft = this.preset(name);
    this.base = this.draft;
    this.baseItems = this.draftItems;
    this.basePreset = name;
  }
  cancel() {
    this.stop?.(false);
    this.confirming = null;
    this.editing = false;
    this.adding = false;
    this.draft = null;
    this.draftItems = null;
    this.gesture = null;
    this.landing = null;
    this.failed = "";
  }
  /** Keeps the draft: by the preset's name while it is left as it is, else its cells. */
  async save() {
    if (!this.draft) return this.cancel();
    this.stop?.(true);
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
    this.draft = compact({ ...layout, [id]: { x: 0, y: bottom, w: k.size[0], h: k.size[1] } });
    this.adding = false;
    requestAnimationFrame(() => this.el?.querySelector(`[data-card="${CSS.escape(id)}"]`)?.scrollIntoView({ behavior: "smooth", block: "center" }));
  }
  /** Takes a card off a board with a library; the cards under it rise into its room. */
  remove(id: string) {
    if (!this.draftItems || !this.draft) return;
    const { [id]: _, ...items } = this.draftItems;
    const { [id]: __, ...layout } = this.draft;
    this.draftItems = items;
    this.draft = compact(layout);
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

  /** The board's measures: a column's pitch, the gaps, its width (px). */
  private measure() {
    const el = this.el!;
    const s = getComputedStyle(el);
    const gx = parseFloat(s.columnGap) || 0, gy = parseFloat(s.rowGap) || 0, inner = el.clientWidth;
    return { gx, gy, inner, col: (inner + gx) / COLS };
  }
  private box(r: Rect, m: { col: number; gx: number; gy: number }): Box {
    return { left: r.x * m.col, top: r.y * ROW, width: r.w * m.col - m.gx, height: r.h * ROW - m.gy };
  }

  /** Moves (`edge` "move") or resizes a card with the pointer, from pressing on it to letting go.
   *  The page scrolls when the pointer nears the top or bottom of the screen; Escape puts
   *  everything back. */
  grab(id: string, edge: Edge, e: PointerEvent) {
    if (!this.editing || e.button !== 0 || this.gesture || !this.el || !this.layout[id]) return;
    e.preventDefault();
    e.stopPropagation();
    const target = e.currentTarget as HTMLElement;
    const pointer = e.pointerId;
    target.setPointerCapture?.(pointer);
    const start = compact($state.snapshot(this.layout) as Layout);
    const m = this.measure();
    const from = start[id];
    this.draft = start;
    this.landing = null;
    this.gesture = { id, edge, start, from, x0: e.clientX + scrollX, y0: e.clientY + scrollY, box: this.box(from, m), aim: { x: from.x, w: from.w, h: from.h }, ...m };
    let client = { x: e.clientX, y: e.clientY };
    const follow = () => this.follow(client.x + scrollX, client.y + scrollY);
    // Near the top or bottom of the screen the page scrolls, faster the nearer, and the card
    // stays under the pointer.
    let frame = 0, then = performance.now();
    const scroll = (now: number) => {
      const zone = Math.min(80, innerHeight / 6), y = client.y, dt = Math.min(48, now - then);
      then = now;
      const depth = y < zone ? -(zone - Math.max(0, y)) : y > innerHeight - zone ? y - (innerHeight - zone) : 0;
      if (depth) {
        const before = scrollY;
        scrollBy(0, (depth / zone) * 1.2 * dt);
        if (scrollY !== before) follow();
      }
      frame = requestAnimationFrame(scroll);
    };
    frame = requestAnimationFrame(scroll);
    const moved = (ev: PointerEvent) => {
      if (ev.pointerId !== pointer) return;
      client = { x: ev.clientX, y: ev.clientY };
      follow();
    };
    const up = (ev: PointerEvent) => { if (ev.pointerId === pointer) end(true); };
    const cancelled = (ev: PointerEvent) => { if (ev.pointerId === pointer) end(false); };
    const lost = () => end(true);
    const key = (k: KeyboardEvent) => { if (k.key === "Escape") { k.preventDefault(); k.stopImmediatePropagation(); end(false); } };
    const selection = document.body.style.userSelect;
    document.body.style.userSelect = "none";
    document.documentElement.dataset.arranging = edge === "move" ? "move" : `${edge}-resize`;
    const end = (drop: boolean) => {
      cancelAnimationFrame(frame);
      target.removeEventListener("pointermove", moved);
      target.removeEventListener("pointerup", up);
      target.removeEventListener("pointercancel", cancelled);
      target.removeEventListener("lostpointercapture", lost);
      window.removeEventListener("keydown", key, true);
      document.body.style.userSelect = selection;
      delete document.documentElement.dataset.arranging;
      if (target.hasPointerCapture?.(pointer)) target.releasePointerCapture(pointer);
      this.stop = null;
      if (!this.gesture) return;
      if (!drop) this.draft = this.gesture.start;
      this.gesture = null;
      // Let go, the card glides from under the pointer into its spot, over the others until it's there.
      this.land(id);
    };
    this.stop = end;
    target.addEventListener("pointermove", moved);
    target.addEventListener("pointerup", up);
    target.addEventListener("pointercancel", cancelled);
    target.addEventListener("lostpointercapture", lost);
    window.addEventListener("keydown", key, true);
  }
  private landTimer: ReturnType<typeof setTimeout> | undefined;
  private land(id: string) {
    clearTimeout(this.landTimer);
    this.landing = id;
    this.landTimer = setTimeout(() => { if (this.landing === id) this.landing = null; }, 260);
  }
  /** The pointer at (x, y) in the page: the card in hand follows it, and the layout is worked out
   *  for where it has it. */
  private follow(px: number, py: number) {
    const g = this.gesture;
    if (!g) return;
    const dx = px - g.x0, dy = py - g.y0;
    const b = this.box(g.from, g), min = this.box({ x: 0, y: 0, ...MIN }, g);
    if (g.edge === "move") {
      // No further down than under the last of the others, so the page doesn't grow under it.
      const floor = Math.max(0, ...Object.entries(g.start).filter(([k]) => k !== g.id).map(([, r]) => r.y + r.h)) * ROW;
      g.box = { ...b, left: Math.min(Math.max(0, b.left + dx), g.inner - b.width), top: Math.min(Math.max(0, b.top + dy), floor) };
      const x = Math.max(0, Math.min(COLS - g.from.w, hold(g.box.left / g.col, g.aim.x, 1)));
      g.aim = { ...g.aim, x };
      const r = move(g.start, g.id, x, g.box.top / ROW, g.at);
      g.at = r.at;
      if (!same(r.layout, this.draft ?? {})) this.draft = r.layout;
      return;
    }
    let left = b.left, right = b.left + b.width, bottom = b.top + b.height;
    let { x, w, h } = g.aim;
    if (g.edge.includes("w")) {
      left = Math.min(Math.max(0, left + dx), right - min.width);
      x = Math.min(hold(left / g.col, x, 1), g.from.x + g.from.w - MIN.w);
      w = g.from.x + g.from.w - x;
    }
    if (g.edge.includes("e")) {
      right = Math.max(Math.min(g.inner, right + dx), left + min.width);
      w = Math.max(hold((right + g.gx) / g.col, x + w, 1) - x, MIN.w);
      w = Math.min(w, COLS - x);
    }
    if (g.edge.includes("s")) {
      bottom = Math.max(bottom + dy, b.top + min.height);
      h = Math.max(hold((bottom + g.gy) / ROW - g.from.y, h, STEP), MIN.h);
      h = snap(h);
    }
    g.box = { left, top: b.top, width: right - left, height: bottom - b.top };
    if (x === g.aim.x && w === g.aim.w && h === g.aim.h) return;
    g.aim = { x, w, h };
    this.draft = resize(g.start, g.id, g.aim);
  }

  /** The keyboard's way to arrange: arrows move the card a column across or past the next card up
   *  or down; with Shift they resize it a column or a step. */
  nudge(id: string, key: string, sized: boolean): boolean {
    const l = this.draft;
    if (!this.editing || this.gesture || !l?.[id]) return false;
    const r = l[id];
    let next: Layout | null = null;
    if (sized) {
      const cell = { x: r.x, w: r.w, h: r.h };
      if (key === "ArrowRight") cell.w = Math.min(COLS - r.x, r.w + 1);
      else if (key === "ArrowLeft") cell.w = Math.max(MIN.w, r.w - 1);
      else if (key === "ArrowDown") cell.h = r.h + STEP;
      else if (key === "ArrowUp") cell.h = Math.max(MIN.h, r.h - STEP);
      else return false;
      next = resize(l, id, cell);
    } else if (key === "ArrowLeft" || key === "ArrowRight") {
      next = move(l, id, r.x + (key === "ArrowLeft" ? -1 : 1), r.y).layout;
    } else if (key === "ArrowUp" || key === "ArrowDown") {
      // A step at a time until it is past the next card that way.
      const dir = key === "ArrowUp" ? -1 : 1;
      for (let top = r.y + dir * STEP; top >= -STEP && top <= r.y + 2000; top += dir * STEP) {
        const t = move(l, id, r.x, Math.max(0, top)).layout;
        if (!same(t, l)) { next = t; break; }
      }
    } else return false;
    if (next && !same(next, l)) this.draft = next;
    return true;
  }
}

/** The board on screen, for the app's Edit button. */
export const editor = $state<{ board: Board | null }>({ board: null });

const KEY = Symbol("board");
export const provideBoard = (b: Board | null) => setContext(KEY, b);
export const useBoard = () => getContext<Board | null | undefined>(KEY) ?? null;
