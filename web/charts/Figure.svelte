<script lang="ts">
  import { surface, type Pen } from "./canvas.ts";
  import { style } from "./theme.svelte.ts";

  // A chart drawn with the pen (canvas.ts), filling the box it is put in (a positioned one). `draw` is called with the
  // pen whenever anything it reads changes (its data, what is pointed at, the box's size, the
  // page's colours or font), and paints the whole chart. `onpoint` hears where the pointer or a
  // finger is on it. `label` names it for a screen reader; without one it is decoration.
  let { draw, onpoint, label }: { draw: (c: Pen) => void; onpoint?: (at: { x: number; y: number } | null, touch: boolean) => void; label?: string } = $props();
  let el = $state<HTMLDivElement>();
  let size = $state.raw({ w: 0, h: 0 });
  let on = $state.raw<ReturnType<typeof surface>>();
  $effect(() => {
    if (!el) return;
    const made = surface(el, (w, h) => (size = { w, h }), onpoint ? (at, touch) => onpoint?.(at, touch) : undefined);
    on = made;
    return () => { on = undefined; made.destroy(); };
  });
  $effect(() => {
    void style.version;
    if (on && size.w && size.h) on.paint(draw);
  });
</script>

<div bind:this={el} class="figure" role={label ? "img" : undefined} aria-label={label} aria-hidden={label ? undefined : true} data-drawn={size.w ? "" : undefined}></div>

<style>
  .figure { position: absolute; inset: 0; }
</style>
