<script lang="ts">
  import type { Snippet } from "svelte";
  import { Board, editor, provideBoard, ROW, WIDE, type LayoutStore, type Presets } from "./state.svelte.ts";

  // The part of a page its cards sit in (state.svelte.ts).
  let { page, presets, fallback, store, children }: { page: string; presets: Presets; fallback: string; store: LayoutStore; children: Snippet } = $props();
  // svelte-ignore state_referenced_locally
  const board = new Board(page, presets, fallback, store);
  provideBoard(board);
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
      if (board.confirming) board.confirming = null; else board.cancel();
    };
    window.addEventListener("keydown", key);
    return () => { wide.removeEventListener("change", follow); window.removeEventListener("keydown", key); if (editor.board === board) editor.board = null; };
  });
  const landing = $derived(board.gesture ? board.layout[board.gesture.id] : null);
</script>

<div class="board" class:grid={board.wide} class:editing={board.editing} bind:this={el} bind:clientWidth={board.width}
  style:--rows={board.rows} style:--row="{ROW}px">
  {#if landing}<div class="landing" style:grid-area="{landing.y + 1} / {landing.x + 1} / span {landing.h} / span {landing.w}"></div>{/if}
  {@render children()}
  {#if board.editing}<div class="room" style:grid-row="{board.rows} / span 1"></div>{/if}
</div>

<style>
  .board { position: relative; display: flex; flex-direction: column; gap: var(--board-gap-y); min-width: 0; }
  /* Rows of ROW px pitch whatever the gap: a cell h rows tall is h × ROW − gap. */
  .board.grid {
    display: grid; grid-template-columns: repeat(24, minmax(0, 1fr)); grid-auto-rows: calc(var(--row) - var(--board-gap-y));
    column-gap: var(--board-gap-x); row-gap: var(--board-gap-y);
    padding: var(--board-pad); margin: calc(var(--board-pad) * -1); background: var(--board-bg);
  }
  .board.editing { user-select: none; -webkit-user-select: none; }
  .landing { z-index: 0; border-radius: var(--card-radius); background: color-mix(in srgb, var(--accent) 8%, transparent); outline: 1.5px dashed color-mix(in srgb, var(--accent) 50%, transparent); outline-offset: -1.5px; }
  .room { grid-column: 1 / -1; }
</style>
