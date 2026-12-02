<script lang="ts" generics="T extends string | boolean">
  import type { Snippet } from "svelte";

  // A row of choices in a grey well, the one picked in ink: 1H / 1D / All, AUD / USD. `short` is
  // what a choice shows when its name is longer (1D for Day); its name is still what it is called.
  let { options, value, onpick, label, size = "sm", item }: {
    options: { value: T; label: string; short?: string; title?: string }[]; value: T; onpick: (v: T) => void; label: string;
    size?: "xs" | "sm" | "md"; item?: Snippet<[{ value: T; label: string }]>;
  } = $props();
  // Where the choice picked sits: the thumb under it slides there when another is.
  let el = $state<HTMLElement>();
  let thumb = $state<{ x: number; w: number } | null>(null);
  $effect(() => {
    void value; void options;
    if (!el) return;
    const place = () => { const on = el!.querySelector<HTMLElement>("button.on"); thumb = on ? { x: on.offsetLeft, w: on.offsetWidth } : null; };
    place();
    const sized = new ResizeObserver(place);
    sized.observe(el);
    return () => sized.disconnect();
  });
</script>

<span class="seg {size}" class:slides={!!thumb} role="group" aria-label={label} bind:this={el}>
  {#if thumb}<i class="thumb" aria-hidden="true" style:width="{thumb.w}px" style:translate="{thumb.x}px 0"></i>{/if}
  {#each options as o (String(o.value))}
    <button type="button" aria-pressed={o.value === value} aria-label={o.short || item ? o.label : undefined} class:on={o.value === value} title={o.title} onclick={() => onpick(o.value)}>
      {#if item}{@render item(o)}{:else}{o.short ?? o.label}{/if}
    </button>
  {/each}
</span>

<style>
  /* A well, the choice picked a flat fill in it that slides between them. */
  .seg { position: relative; display: inline-flex; flex: none; gap: 2px; padding: 3px; border-radius: var(--control-radius); background: var(--well); box-shadow: var(--well-edge); }
  .thumb { position: absolute; left: 0; top: 3px; bottom: 3px; border-radius: var(--control-radius); background: var(--chip); box-shadow: var(--chip-edge); pointer-events: none;
    transition: translate 0.32s cubic-bezier(0.3, 1.25, 0.4, 1), width 0.32s var(--ease); }
  button {
    position: relative; display: inline-flex; align-items: center; justify-content: center; gap: 5px;
    height: 24px; padding: 0 11px; border: 0; border-radius: var(--control-radius); background: none;
    color: var(--text-2); font-size: var(--t-sm); font-weight: 550; white-space: nowrap;
    transition: color var(--fast) ease, scale var(--fast) var(--ease);
  }
  .xs button { height: 22px; padding: 0 8px; font-size: var(--t-xs); }
  .md button { height: 30px; padding: 0 15px; font-size: var(--t-md); }
  @media (hover: hover) { button:not(.on):hover { color: var(--text); } }
  button:active { scale: 0.96; }
  button.on { color: var(--text); }
  /* Until the thumb is placed (the page as the server drew it), the choice wears it itself. */
  .seg:not(.slides) button.on { background: var(--chip); box-shadow: var(--chip-edge); }
  @media (pointer: coarse) { button { height: 32px; } .xs button { height: 28px; } .md button { height: 36px; } }
</style>
