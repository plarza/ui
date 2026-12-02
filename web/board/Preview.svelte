<script lang="ts">
  import type { Snippet } from "svelte";
  import { provideBoard, type Item, type Kind } from "./state.svelte.ts";

  // A card as it would be on the board, drawn by the page's own `card` with the settings picked,
  // live, scaled down to fit a gallery tile. It belongs to no board, so it is neither placed nor
  // moved, and nothing in it can be clicked: the tile is the button.
  let { k, config, card }: { k: Kind; config?: Record<string, string>; card: Snippet<[{ id: string } & Item]> } = $props();
  provideBoard(null);
  /** The width a card of this kind has on a board 1400 px wide, and its height in its cell. */
  const width = $derived(Math.max(360, Math.round((k.size[0] / 24) * 1400)));
  const height = $derived(Math.min(700, k.size[1] * 10));
  let box = $state(0);
  const scale = $derived(box ? Math.min(1, box / width) : 0.5);
</script>

<div class="preview" bind:clientWidth={box} style:height="{Math.round(height * scale)}px">
  <div class="frame" inert style:width="{width}px" style:height="{height}px" style:transform="scale({scale})">
    {@render card({ id: `preview:${k.kind}`, kind: k.kind, ...(config ? { config } : {}) })}
  </div>
</div>

<style>
  .preview { position: relative; overflow: hidden; border-radius: var(--card-radius); background: var(--card-fill-bg, var(--surface)); box-shadow: var(--card-edge); }
  .frame { position: absolute; top: 0; left: 0; transform-origin: top left; display: flex; flex-direction: column; pointer-events: none; }
  .frame > :global(.card) { flex: 1; min-height: 0; height: auto; box-shadow: none; }
</style>
