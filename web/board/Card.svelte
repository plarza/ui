<script lang="ts">
  import type { Snippet } from "svelte";
  import Glyph from "./Glyph.svelte";
  import { provideBoard, useBoard } from "./state.svelte.ts";
  import { layer } from "./overlay.ts";

  // A card: the panel every block of a page sits in. Its head is the same everywhere: the title,
  // what it counts (`meta`), a control or two (`tools`), and a button that fills the screen with
  // it; more controls than that sit in a row under it (`bar`). On a board it sits in its cell, and while the board is edited it can be moved and resized.
  // Its content hears whether it has a size of its own to fill (fullscreen, or a cell).
  let { id, title, label, meta, tools, bar, tall, flush = false, opens = false, full = $bindable(false), children }: {
    id: string; title: string; meta?: Snippet | string; tools?: Snippet;
    /** Its controls, when it has more than a couple: a row of their own under the head. */
    bar?: Snippet;
    /** Its name to a screen reader, when the title alone doesn't say it (a title that changes). */
    label?: string;
    /** Its height in a single column (a phone), for a card whose content scrolls inside it. */
    tall?: string;
    /** Content edge to edge (a table), not inset. */
    flush?: boolean;
    /** A click anywhere on the card that isn't on a control fills the screen with it. */
    opens?: boolean;
    /** Filling the screen; bound by a card that shows something else then. */
    full?: boolean;
    children: Snippet<[{ full: boolean; fill: boolean }]>;
  } = $props();
  const board = useBoard();
  provideBoard(null);
  // Said as it is made, not in an effect, so the server draws it in its cell too.
  // svelte-ignore state_referenced_locally
  const leave = board?.register(id);
  $effect(() => leave);
  $effect(() => { if (full) return layer(() => (full = false)); });
  $effect(() => { if (board?.editing) full = false; });
  // Being moved, it keeps its cell and follows the pointer from there.
  const lift = $derived(board?.lift(id) ?? null);
  const cell = $derived(board?.wide ? (lift ? board.gesture!.from : board.layout[id]) : null);
  const held = $derived(board?.gesture?.id === id);
  const editing = $derived(!!board?.editing && !!cell);
  const edges = ["n", "s", "e", "w", "ne", "nw", "se", "sw"];
  const control = "a, button, input, select, textarea, label, summary, [role=button], [data-own-click]";
  function open(e: MouseEvent) {
    if (!opens || full || editing || (e.target as Element).closest(control) || getSelection()?.toString()) return;
    full = true;
  }
</script>

{#if full}<div class="scrim" role="presentation" onclick={() => (full = false)}></div>{/if}
<!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions: the head's button does the same from the keyboard -->
<section class="card" class:full class:cell={!!cell} class:held class:editing class:opens={opens && !full && !editing} data-card={id} aria-label={label ?? title} onclick={open}
  role={full ? "dialog" : undefined} aria-modal={full ? "true" : undefined}
  style:grid-area={cell ? `${cell.y + 1} / ${cell.x + 1} / span ${cell.h} / span ${cell.w}` : undefined}
  style:transform={lift ? `translate(${lift.x}px, ${lift.y}px)` : undefined}
  style:--tall={tall}>
  <div class="head">
    <span class="tools">
      {#if tools}{@render tools()}{/if}
      <button type="button" class="ib" aria-label={full ? "Leave fullscreen" : `${title} fullscreen`} title={full ? "Leave fullscreen" : `${title} fullscreen`} aria-pressed={full} onclick={() => (full = !full)}><Glyph name={full ? "shrink" : "expand"} size={13} /></button>
    </span>
    <h2>{title}</h2>
    {#if typeof meta === "string"}{#if meta}<span class="meta">{meta}</span>{/if}{:else if meta}<span class="meta">{@render meta()}</span>{/if}
  </div>
  {#if bar}<div class="bar">{@render bar()}</div>{/if}
  <div class="body" class:flush>
    <svelte:boundary onerror={(e) => console.error(`${title}:`, e)}>
      {@render children({ full, fill: full || !!cell })}
      {#snippet failed(_, retry)}<p class="broken">{title} couldn't be drawn. <button onclick={retry}>Try again</button></p>{/snippet}
    </svelte:boundary>
  </div>
  {#if editing && board}
    <div class="mover" role="button" tabindex="-1" aria-label="Move {title}" onpointerdown={(e) => board.grab(id, "move", e)}>
      <span class="grip"><Glyph name="move" size={13} />{title}</span>
    </div>
    {#if board.library}<button type="button" class="remove" aria-label="Remove {title}" title="Remove {title}" onclick={() => board.remove(id)} onpointerdown={(e) => e.stopPropagation()}><Glyph name="close" size={13} /></button>{/if}
    {#each edges as edge (edge)}<div class="handle {edge}" role="button" tabindex="-1" aria-label="Resize {title} {edge}" onpointerdown={(e) => board.grab(id, edge, e)}></div>{/each}
  {/if}
</section>

<style>
  .card {
    position: relative; display: flex; flex-direction: column; min-width: 0; min-height: 0;
    background: var(--card-fill-bg); border-radius: var(--card-radius); box-shadow: var(--card-edge);
  }
  /* In a single column, a card whose content scrolls is as tall as it asks. */
  .card:not(.cell):not(.full) { height: var(--tall, auto); }
  .card.cell { overflow: hidden; }
  /* Narrower than WIDE (state.svelte.ts), as the server draws a phone a grid it can't show. */
  @media (max-width: 999.98px) { .card.cell:not(.full) { height: var(--tall, auto); overflow: visible; } }
  .card.opens { cursor: pointer; }
  @media (hover: hover) { .card.opens { transition: box-shadow var(--fast) ease; } .card.opens:hover { box-shadow: var(--card-edge), 0 0 0 1px color-mix(in srgb, var(--text-3) 45%, transparent); } }
  .ib { position: relative; display: grid; place-items: center; flex: none; width: 28px; height: 28px; padding: 0; border: 0; border-radius: 50%; background: none; color: var(--text-3); cursor: pointer; transition: color var(--fast) ease, background-color var(--fast) ease, scale var(--fast) var(--ease); }
  .ib::after { content: ""; position: absolute; inset: -5px; }
  @media (hover: hover) { .ib:hover { color: var(--text); background: var(--hover); } }
  .ib:active { scale: 0.92; }
  .ib[aria-pressed="true"] { color: var(--text); background: var(--hover); }
  .card.held { z-index: 5; box-shadow: 0 0 0 2px var(--accent), var(--pop); will-change: transform; }
  .card.editing:not(.held) { transition: none; }

  /* The head: its controls hold the top right corner; the title and what it counts run from the
     left, the count dropping under the title when there is no room beside it. */
  .head { flex: none; min-height: var(--head-h); padding: 10px calc(var(--card-pad) - 8px) 6px var(--card-pad); }
  .head::after { content: ""; display: block; clear: both; }
  .tools { float: right; display: flex; align-items: center; gap: 4px; height: 28px; margin-left: 12px; }
  h2 { display: inline-block; vertical-align: middle; margin-right: 8px; font-size: var(--title-size); font-weight: var(--title-weight); line-height: 28px; text-transform: var(--title-case); letter-spacing: var(--title-track); color: var(--title-color); white-space: nowrap; }
  .meta { display: inline-block; vertical-align: middle; max-width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: var(--t-sm); line-height: 20px; color: var(--text-3); font-family: var(--num); }
  .bar { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; flex: none; padding: 2px var(--card-pad) 12px; }
  .body { display: flex; flex-direction: column; flex: 1; min-height: 0; padding: 0 var(--card-pad) var(--card-pad); }
  /* Edge to edge (a table): its band of headings and its rows keep a little room to be round. */
  .body.flush { padding: 0 0 8px; --table-inset: 8px; }
  .broken { padding: 12px 0; color: var(--text-3); font-size: var(--t-sm); }
  .broken button { margin-left: 6px; border: 0; background: var(--chip); box-shadow: var(--chip-edge); border-radius: var(--r-pill); padding: 3px 11px; color: var(--text); font-size: var(--t-xs); font-weight: 500; }

  /* Fullscreen: over the page, under the header, the page dimmed. */
  .scrim { position: fixed; inset: 0; z-index: 41; background: var(--scrim); backdrop-filter: blur(10px); -webkit-backdrop-filter: blur(10px); animation: fade-in var(--med) ease-out; }
  .card.full {
    position: fixed; z-index: 42; inset: calc(var(--header) + 6px) var(--edge-r) 14px var(--edge-l); height: auto; grid-area: auto;
    background: var(--card-fill-bg); border-radius: var(--r-xl); box-shadow: var(--pop); overflow: auto; animation: rise-in var(--med) var(--ease);
  }
  .card.full .head { min-height: 60px; padding-top: 16px; }
  .card.full h2 { font-size: var(--t-xl); }
  @media (max-width: 600px) {
    .card.full { inset: env(safe-area-inset-top, 0px) 0 0 0; border-radius: var(--r-xl) var(--r-xl) 0 0; padding-bottom: env(safe-area-inset-bottom, 0px); }
    .card.full h2 { font-size: var(--t-lg); }
  }

  /* Editing: the content dimmed under a surface that moves it, handles on its edges that resize it. */
  .mover { position: absolute; inset: 0; z-index: 8; display: grid; place-items: center; cursor: grab; touch-action: none; border-radius: inherit;
    background: color-mix(in srgb, var(--surface) 66%, transparent); box-shadow: inset 0 0 0 1px var(--line); backdrop-filter: blur(2px); -webkit-backdrop-filter: blur(2px);
    transition: box-shadow var(--fast) ease; }
  @media (hover: hover) { .mover:hover { box-shadow: inset 0 0 0 1.5px var(--text-3); } }
  .held .mover { cursor: grabbing; }
  .grip { display: inline-flex; align-items: center; gap: 7px; height: 32px; padding: 0 15px; border-radius: var(--r-pill); background: var(--accent); color: var(--on-accent); font-size: var(--t-sm); font-weight: 500; pointer-events: none; }
  .remove { position: absolute; top: 10px; right: 10px; z-index: 10; display: grid; place-items: center; width: 28px; height: 28px; padding: 0; border: 0; border-radius: 50%;
    background: var(--accent); color: var(--on-accent); cursor: pointer; box-shadow: 0 4px 14px rgb(0 0 0 / 0.2); transition: scale var(--fast) var(--ease); }
  .remove:active { scale: 0.92; }
  .handle { position: absolute; z-index: 9; display: grid; place-items: center; touch-action: none; }
  .handle::after { content: ""; display: block; border-radius: 999px; background: var(--accent); box-shadow: 0 0 0 2px var(--surface); transition: transform var(--fast) ease; }
  .handle:hover::after { transform: scale(1.25); }
  .handle.n, .handle.s { left: 50%; width: 56px; height: 20px; margin-left: -28px; cursor: ns-resize; }
  .handle.e, .handle.w { top: 50%; width: 20px; height: 56px; margin-top: -28px; cursor: ew-resize; }
  .handle.n::after, .handle.s::after { width: 28px; height: 5px; }
  .handle.e::after, .handle.w::after { width: 5px; height: 28px; }
  .handle.n { top: 0; } .handle.s { bottom: 0; } .handle.e { right: 0; } .handle.w { left: 0; }
  .handle.ne, .handle.nw, .handle.se, .handle.sw { width: 26px; height: 26px; }
  .handle.ne::after, .handle.nw::after, .handle.se::after, .handle.sw::after { width: 11px; height: 11px; }
  .handle.ne { top: 0; right: 0; cursor: nesw-resize; } .handle.sw { bottom: 0; left: 0; cursor: nesw-resize; }
  .handle.nw { top: 0; left: 0; cursor: nwse-resize; } .handle.se { bottom: 0; right: 0; cursor: nwse-resize; }
</style>
