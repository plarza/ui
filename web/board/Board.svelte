<script lang="ts">
  import type { Snippet } from "svelte";
  import { Board, editor, provideBoard, ROW, WIDE, type Item, type Kind, type LayoutStore, type Presets } from "./state.svelte.ts";
  import Card from "./Card.svelte";
  import Library from "./Library.svelte";

  // The part of a page its cards sit in (state.svelte.ts). Its cards are the page's own
  // (`children`), or with a `library`, those the account picked from it, each drawn by `card`
  // from its id, kind and settings.
  // Until `ready`, a card in the layout the page hasn't drawn yet (its data on the way, or drawn a
  // frame later) is held open in its cell by an empty card with its title from `titles` (in the
  // page's order), so every card appears where it stays.
  let { page, presets, fallback, store, library, card, titles, ready = true, children }: {
    page: string; presets: Presets; fallback: string; store: LayoutStore;
    library?: Kind[]; card?: Snippet<[{ id: string } & Item]>;
    titles?: Record<string, string>; ready?: boolean; children?: Snippet;
  } = $props();
  // svelte-ignore state_referenced_locally
  const board = new Board(page, presets, fallback, store, library ?? null);
  // svelte-ignore state_referenced_locally
  board.ready = ready;
  provideBoard(board);
  $effect.pre(() => { board.library = library ?? null; board.ready = ready; });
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
  // Where the card in hand lands, under it.
  const spot = $derived(board.gesture ? board.layout[board.gesture.id] : null);
  // A library's cards in reading order, for a phone's single column and the keyboard; while
  // arranging, as they were, as a card moved in the page loses the pointer.
  const order = $derived.by(() => {
    const l = board.layout, e = Object.entries(board.items);
    return board.editing ? e : e.sort(([a], [b]) => (l[a]?.y ?? 0) - (l[b]?.y ?? 0) || (l[a]?.x ?? 0) - (l[b]?.x ?? 0));
  });
  // In the page's order, as `titles` has them, for a phone's single column.
  const waiting = $derived.by(() => {
    if (board.ready || board.library) return [];
    const ids = Object.keys(board.layout).filter((id) => !board.ids.includes(id));
    const order = Object.keys(titles ?? {});
    const at = (id: string) => (order.includes(id) ? order.indexOf(id) : order.length);
    return ids.sort((a, b) => at(a) - at(b));
  });
</script>

<div class="board" class:editing={board.editing}>
  <div class="cards" class:editing={board.editing} bind:this={el} style:--rows={board.rows} style:--row="{ROW}px">
    {#if spot}<div class="spot" style:--x={spot.x} style:--y={spot.y} style:--w={spot.w} style:--h={spot.h}></div>{/if}
    {#if card}
      {#each order as [id, item] (id)}{@render card({ id, ...item })}{/each}
    {:else if children}{@render children()}{/if}
    {#each waiting as id (id)}<Card {id} title={titles?.[id] ?? ""} shell />{/each}
  </div>
</div>
{#if board.library && board.adding}<Library {board} {card} />{/if}

<style>
  .board { min-width: 0; }
  .cards { --gx: var(--board-gap-x); --gy: var(--board-gap-y); --glide: cubic-bezier(0.2, 0, 0, 1);
    display: flex; flex-direction: column; gap: var(--gy); column-gap: var(--gx); row-gap: var(--gy); min-width: 0; }
  /* At WIDE (state.svelte.ts) and up, the grid: every card placed from its cell by CSS alone, so
     the server draws it where it stays. */
  @media (min-width: 1000px) {
    .board { padding: var(--board-pad); margin: calc(var(--board-pad) * -1); background: var(--board-bg); }
    .cards { display: block; position: relative; height: calc(var(--rows) * var(--row) - var(--gy)); }
    .spot, .cards > :global(.card.cell:not(.full)) { position: absolute;
      left: calc((100% + var(--gx)) * var(--x) / 24); top: calc(var(--y) * var(--row));
      width: calc((100% + var(--gx)) * var(--w) / 24 - var(--gx)); height: calc(var(--h) * var(--row) - var(--gy)); }
    /* The card in hand, and the one let go, over every other card and its handles. */
    .cards > :global(.card.cell.held:not(.full)), .cards > :global(.card.cell.landing:not(.full)) { z-index: 20; }
    /* The card in hand, where the pointer has it. */
    .cards > :global(.card.held:not(.full)) { left: var(--hl); top: var(--ht); width: var(--hw); height: var(--hh); }
  }
  /* Being arranged: a dot at each corner of the grid's cells, and the cards gliding to where
     they go; the one in hand follows the pointer, and let go, glides into its spot. */
  .cards.editing { user-select: none; -webkit-user-select: none; }
  .cards.editing::before { content: ""; position: absolute; inset: calc(var(--gy) / -2) calc(var(--gx) / -2); pointer-events: none;
    background: radial-gradient(circle, var(--text-3) 1px, transparent 1.6px) calc(-100% / 46) -25px / calc(100% / 24) 50px; }
  .cards.editing > :global(.card.cell) { transition: left 220ms var(--glide), top 220ms var(--glide); }
  .cards.editing > :global(.card.held) { transition: none; }
  .cards > :global(.card.landing) { transition: left 220ms var(--glide), top 220ms var(--glide), width 220ms var(--glide), height 220ms var(--glide); }
  .spot { z-index: 0; border-radius: var(--card-radius); background: var(--sunken); outline: 1.5px dashed var(--text-3); outline-offset: -1.5px;
    transition: left 160ms var(--glide), top 160ms var(--glide), width 160ms var(--glide), height 160ms var(--glide); }
  @media (prefers-reduced-motion: reduce) { .spot, .cards > :global(.card) { transition: none !important; } }
</style>
