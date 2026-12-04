<script lang="ts">
  import type { Snippet } from "svelte";
  import { Board, editor, provideBoard, ROW, WIDE, type Item, type Kind, type LayoutStore, type Presets } from "./state.svelte.ts";
  import Library from "./Library.svelte";

  // The part of a page its cards sit in (state.svelte.ts). Its cards are the page's own
  // (`children`), or with a `library`, those the account picked from it, each drawn by `card`
  // from its id, kind and settings.
  let { page, presets, fallback, store, library, card, children }: {
    page: string; presets: Presets; fallback: string; store: LayoutStore;
    library?: Kind[]; card?: Snippet<[{ id: string } & Item]>; children?: Snippet;
  } = $props();
  // svelte-ignore state_referenced_locally
  const board = new Board(page, presets, fallback, store, library ?? null);
  provideBoard(board);
  $effect(() => { board.library = library ?? null; });
  let el: HTMLElement;
  $effect(() => {
    board.el = el;
    editor.board = board;
    const wide = matchMedia(WIDE);
    const follow = () => { board.wide = wide.matches; if (!wide.matches && board.editing) board.cancel(); };
    follow();
    wide.addEventListener("change", follow);
    const key = (e: KeyboardEvent) => {
      if (e.key !== "Escape" || !board.editing || board.gesture) return;
      if (board.adding) board.adding = false; else if (board.confirming) board.confirming = null; else board.cancel();
    };
    window.addEventListener("keydown", key);
    return () => { wide.removeEventListener("change", follow); window.removeEventListener("keydown", key); if (editor.board === board) editor.board = null; };
  });
  // Moving a card: the cell it will land on, under it. Resizing one: its outline under the pointer.
  const landing = $derived(board.gesture?.edge === "move" ? board.layout[board.gesture.id] : null);
  const outline = $derived(board.outline);
  // The page's first moment: its cards fade in one after another.
  let arriving = $state(true);
  $effect(() => { const t = setTimeout(() => (arriving = false), 1200); return () => clearTimeout(t); });
</script>

<div class="board" class:grid={board.wide} class:editing={board.editing} class:arriving bind:this={el} bind:clientWidth={board.width}
  style:--rows={board.rows} style:--row="{ROW}px">
  {#if landing}<div class="landing" style:grid-area="{landing.y + 1} / {landing.x + 1} / span {landing.h} / span {landing.w}"></div>{/if}
  {#if outline}<div class="outline" style:left="calc(var(--board-pad) + {outline.left}px)" style:top="calc(var(--board-pad) + {outline.top}px)" style:width="{outline.width}px" style:height="{outline.height}px"></div>{/if}
  {#if card}
    {#each Object.entries(board.items).sort(([a], [b]) => (board.layout[a]?.y ?? 0) - (board.layout[b]?.y ?? 0) || (board.layout[a]?.x ?? 0) - (board.layout[b]?.x ?? 0)) as [id, item] (id)}
      {@render card({ id, ...item })}
    {/each}
  {:else if children}{@render children()}{/if}
  {#if board.editing}<div class="room" style:grid-row="{board.rows} / span 1"></div>{/if}
</div>
{#if board.library && board.adding}<Library {board} {card} />{/if}

<style>
  .board { position: relative; display: flex; flex-direction: column; gap: var(--board-gap-y); min-width: 0; }
  /* Rows of ROW px pitch whatever the gap: a cell h rows tall is h × ROW − gap. */
  /* The grid at WIDE (state.svelte.ts) and up only: the server draws it whatever the screen. */
  @media (min-width: 1000px) { .board.grid {
    display: grid; grid-template-columns: repeat(24, minmax(0, 1fr)); grid-auto-rows: calc(var(--row) - var(--board-gap-y));
    column-gap: var(--board-gap-x); row-gap: var(--board-gap-y);
    padding: var(--board-pad); margin: calc(var(--board-pad) * -1); background: var(--board-bg);
  } }
  /* Being arranged: the grid its cards snap to, a dot at each corner of a cell. */
  .board.editing { user-select: none; -webkit-user-select: none;
    background-image: radial-gradient(circle, var(--text-3) 1px, transparent 1.6px);
    background-size: calc((100% + var(--board-gap-x)) / 24) 50px; background-position: calc(var(--board-gap-x) / -2 - (100% + var(--board-gap-x)) / 48) -30px; }
  .outline { position: absolute; z-index: 7; border-radius: var(--card-radius); outline: 2px solid var(--accent); outline-offset: -1px; pointer-events: none; }
  .landing { z-index: 0; border-radius: var(--card-radius); background: var(--sunken); outline: 1.5px dashed var(--text-3); outline-offset: -1.5px; }
  .room { grid-column: 1 / -1; }
  /* Arriving: opacity only, so nothing is ever anywhere but its place. */
  .arriving > :global(.card) { animation: card-in 0.5s ease-out both; }
  .arriving > :global(.card:nth-child(2)) { animation-delay: 40ms; }
  .arriving > :global(.card:nth-child(3)) { animation-delay: 80ms; }
  .arriving > :global(.card:nth-child(4)) { animation-delay: 120ms; }
  .arriving > :global(.card:nth-child(5)) { animation-delay: 160ms; }
  .arriving > :global(.card:nth-child(6)) { animation-delay: 200ms; }
  .arriving > :global(.card:nth-child(n + 7)) { animation-delay: 240ms; }
  @keyframes card-in { from { opacity: 0; } }
</style>
