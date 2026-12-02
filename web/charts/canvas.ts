// The site's own chart library, its ground: a canvas the size of its element, sharp on any
// screen, and a pen that draws on it in the page's colours. Every chart on the site is drawn with
// it: values over time by plot.ts (a line, candles, a scale that zooms), and each other chart
// (bars by the hour, a distribution, a flow, a forecast, a sparkline) by its own few lines of pen
// strokes in a Figure (Figure.svelte), which paints again whenever what it reads changes.
//
// The pen speaks in the page's own terms: a colour is a hex or one of the page's (`var(--gain)`),
// a shape is a rectangle, a line, a circle or a path written as SVG writes one. What a chart drew
// is also kept as plain facts (`mark`), on its element, so a test reads the bars' values without
// reading pixels.

export type Paint = { fill?: string; stroke?: string; width?: number; dash?: number[]; opacity?: number; cap?: CanvasLineCap; join?: CanvasLineJoin };
export type Type = { fill?: string; size?: number; weight?: number; align?: CanvasTextAlign; baseline?: CanvasTextBaseline; rotate?: number; opacity?: number;
  /** A rim of this colour around the letters, so text over a shape still reads. */
  halo?: string };
export type Pen = {
  /** The canvas's size in CSS pixels. */
  w: number; h: number;
  ctx: CanvasRenderingContext2D;
  /** A colour as the canvas takes one: `var(--name)` read from the page. */
  color: (v: string) => string;
  rect: (x: number, y: number, w: number, h: number, p: Paint & { r?: number }) => void;
  line: (x1: number, y1: number, x2: number, y2: number, p: Paint) => void;
  circle: (cx: number, cy: number, r: number, p: Paint) => void;
  /** A path as SVG writes one ("M0,0L10,4…"). */
  path: (d: string, p: Paint) => void;
  /** Text at a point; its width. */
  text: (s: string, x: number, y: number, t?: Type) => number;
  measure: (s: string, size?: number, weight?: number) => number;
  /** The field every chart is drawn on: faint dots over a box, and a hairline along its foot. */
  field: (x: number, y: number, w: number, h: number) => void;
  /** Something drawn, as a fact for whoever asks the element what is on it. */
  mark: (m: Record<string, unknown>) => void;
};

/** How far apart the field's dots are. */
export const PITCH = 14;

/** A round step near `x`: 1, 2, 2.5 or 5 times a power of ten. */
export function round(x: number) {
  const unit = 10 ** Math.floor(Math.log10(x)), f = x / unit;
  return unit * (f <= 1 ? 1 : f <= 2 ? 2 : f <= 2.5 ? 2.5 : f <= 5 ? 5 : 10);
}

/**
 * A canvas filling `el`. `onsize` hears its size (CSS px) whenever it changes; `onpoint` hears
 * where the pointer or a finger is on it (null when it leaves), and whether it is a finger. `paint(draw)` clears it and draws.
 */
export function surface(el: HTMLElement, onsize: (w: number, h: number) => void, onpoint?: (at: { x: number; y: number } | null, touch: boolean) => void) {
  const canvas = document.createElement("canvas");
  canvas.style.cssText = "position:absolute;left:0;top:0;width:100%;height:100%;display:block";
  el.appendChild(canvas);
  el.style.touchAction = "pan-y";
  const ctx = canvas.getContext("2d")!;
  let w = 0, h = 0;
  const size = () => {
    // Its own size, not as a transform shows it (a scaled preview), so type keeps its size.
    const d = Math.max(1, window.devicePixelRatio || 1);
    const nw = Math.round(el.clientWidth), nh = Math.round(el.clientHeight);
    if (nw === w && nh === h) return;
    w = nw; h = nh;
    canvas.width = Math.round(w * d); canvas.height = Math.round(h * d);
    onsize(w, h);
  };
  const sized = new ResizeObserver(size);
  sized.observe(el);
  size();
  const point = (e: PointerEvent) => { const r = el.getBoundingClientRect(); onpoint?.({ x: e.clientX - r.left, y: e.clientY - r.top }, e.pointerType === "touch"); };
  const gone = (e: PointerEvent) => onpoint?.(null, e.pointerType === "touch");
  if (onpoint) {
    el.addEventListener("pointermove", point);
    el.addEventListener("pointerdown", point);
    el.addEventListener("pointerleave", gone);
    el.addEventListener("pointercancel", gone);
  }

  return {
    paint(draw: (c: Pen) => void) {
      if (!w || !h) return;
      const d = Math.max(1, window.devicePixelRatio || 1), css = getComputedStyle(el), seen = new Map<string, string>();
      const font = css.getPropertyValue("--sans").trim() || css.fontFamily;
      const color = (v: string) => {
        if (!v.startsWith("var(")) return v;
        let c = seen.get(v);
        if (c == null) seen.set(v, (c = css.getPropertyValue(v.slice(4, -1).trim()).trim()));
        return c;
      };
      const marks: Record<string, unknown>[] = [];
      ctx.setTransform(d, 0, 0, d, 0, 0);
      ctx.clearRect(0, 0, w, h);
      const inked = (p: Paint, shape: () => void | Path2D) => {
        ctx.save();
        ctx.globalAlpha = p.opacity ?? 1;
        const path = shape();
        if (p.fill) { ctx.fillStyle = color(p.fill); if (path) ctx.fill(path); else ctx.fill(); }
        if (p.stroke) {
          ctx.strokeStyle = color(p.stroke); ctx.lineWidth = p.width ?? 1; ctx.setLineDash(p.dash ?? []); ctx.lineCap = p.cap ?? "butt"; ctx.lineJoin = p.join ?? "round";
          if (path) ctx.stroke(path); else ctx.stroke();
        }
        ctx.restore();
      };
      const set = (size = 11, weight = 500) => { ctx.font = `${weight} ${size}px ${font}`; };
      draw({
        w, h, ctx, color,
        rect: (x, y, rw, rh, p) => { if (rw > 0 && rh > 0) inked(p, () => { ctx.beginPath(); if (p.r) ctx.roundRect(x, y, rw, rh, Math.min(p.r, rw / 2, rh / 2)); else ctx.rect(x, y, rw, rh); }); },
        line: (x1, y1, x2, y2, p) => inked(p, () => { ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); }),
        circle: (cx, cy, r, p) => inked(p, () => { ctx.beginPath(); ctx.arc(cx, cy, r, 0, 7); }),
        path: (path, p) => { if (path) inked(p, () => new Path2D(path)); },
        text: (s, x, y, t = {}) => {
          ctx.save();
          set(t.size, t.weight);
          ctx.globalAlpha = t.opacity ?? 1; ctx.textAlign = t.align ?? "left"; ctx.textBaseline = t.baseline ?? "alphabetic";
          if (t.rotate) { ctx.translate(x, y); ctx.rotate((t.rotate * Math.PI) / 180); x = 0; y = 0; }
          if (t.halo) { ctx.strokeStyle = color(t.halo); ctx.lineWidth = 4; ctx.lineJoin = "round"; ctx.strokeText(s, x, y); }
          ctx.fillStyle = color(t.fill ?? "var(--text-3)");
          ctx.fillText(s, x, y);
          const width = ctx.measureText(s).width;
          ctx.restore();
          return width;
        },
        measure: (s, size, weight) => { set(size, weight); return ctx.measureText(s).width; },
        field: (x, y, fw, fh) => {
          ctx.save();
          ctx.globalAlpha = 0.3; ctx.fillStyle = color("var(--text-3)");
          for (let py = y + PITCH / 2; py < y + fh; py += PITCH) for (let px = x + PITCH / 2; px < x + fw; px += PITCH) ctx.fillRect(Math.round(px), Math.round(py), 1, 1);
          ctx.globalAlpha = 1; ctx.fillStyle = color("var(--line)");
          ctx.fillRect(x, Math.round(y + fh), fw, 1);
          ctx.restore();
        },
        mark: (m) => { marks.push(m); },
      });
      (el as HTMLElement & { marks?: unknown }).marks = marks;
    },
    destroy() {
      sized.disconnect();
      el.removeEventListener("pointermove", point);
      el.removeEventListener("pointerdown", point);
      el.removeEventListener("pointerleave", gone);
      el.removeEventListener("pointercancel", gone);
      canvas.remove();
    },
  };
}
