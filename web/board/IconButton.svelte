<script lang="ts">
  import type { Snippet } from "svelte";
  import Glyph from "./Glyph.svelte";
  // A bare icon that does one thing, with a finger's worth of target around it: one of the
  // board's own glyphs by name, or the app's own icon as `children`.
  let { icon, label, onclick, pressed, size = 15, title, children }: {
    icon?: "expand" | "shrink" | "move" | "reset" | "check" | "edit" | "layout" | "close" | "plus"; label: string; onclick: (e: MouseEvent) => void;
    pressed?: boolean; size?: number; title?: string; children?: Snippet;
  } = $props();
</script>

<button type="button" class="ib" aria-label={label} title={title ?? label} aria-pressed={pressed} aria-expanded={pressed} {onclick}>{#if children}{@render children()}{:else if icon}<Glyph name={icon} {size} />{/if}</button>

<style>
  .ib { position: relative; display: grid; place-items: center; flex: none; width: 28px; height: 28px; padding: 0; border: 0; border-radius: 50%; background: none; color: var(--text-3); transition: color var(--fast) ease, background-color var(--fast) ease, scale var(--fast) var(--ease); }
  .ib::after { content: ""; position: absolute; inset: -5px; }
  @media (hover: hover) { .ib:hover { color: var(--text); background: var(--hover); } }
  .ib:active { scale: 0.92; }
  .ib[aria-pressed="true"] { color: var(--text); background: var(--hover); }
</style>
