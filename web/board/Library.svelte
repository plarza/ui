<script lang="ts">
  import type { Snippet } from "svelte";
  import Glyph from "./Glyph.svelte";
  import Preview from "./Preview.svelte";
  import type { Board, Item, Kind } from "./state.svelte.ts";
  import { layer } from "./overlay.ts";

  // The board's library, as a gallery: every kind of card it offers, by group, each drawn live as
  // it would be on the board (by the page's own `card`), with the settings it asks for under it.
  // Picking a setting redraws the preview; adding puts that card on the board. A kind can be added
  // as often as wanted, each card with settings of its own.
  let { board, card }: { board: Board; card?: Snippet<[{ id: string } & Item]> } = $props();
  let query = $state("");
  const picks = $state<Record<string, Record<string, string>>>({});
  $effect(() => layer(() => (board.adding = false)));
  const kinds = $derived((board.library ?? []).filter((k) => !query || `${k.title} ${k.about ?? ""} ${k.group ?? ""}`.toLowerCase().includes(query.toLowerCase())));
  const groups = $derived([...new Set(kinds.map((k) => k.group ?? "Cards"))]);
  const on = $derived(Object.values(board.items).reduce<Record<string, number>>((n, i) => ((n[i.kind] = (n[i.kind] ?? 0) + 1), n), {}));
  const pick = (k: Kind, key: string) => picks[k.kind]?.[key] ?? k.options?.find((o) => o.key === key)?.choices[0]?.value ?? "";
  const config = (k: Kind) => (k.options?.length ? Object.fromEntries(k.options.map((o) => [o.key, pick(k, o.key)])) : undefined);
</script>

<div class="scrim" role="presentation" onclick={() => (board.adding = false)}></div>
<div class="library" role="dialog" aria-modal="true" aria-label="Add a card">
  <div class="top">
    <h2>Add a card</h2>
    <input class="field" type="search" placeholder="Search cards" bind:value={query} aria-label="Search cards" />
    <button type="button" class="close" aria-label="Close" onclick={() => (board.adding = false)}><Glyph name="close" size={14} /></button>
  </div>
  <div class="list">
    {#each groups as group (group)}
      <h3>{group}</h3>
      <div class="gallery">
        {#each kinds.filter((k) => (k.group ?? "Cards") === group) as k (k.kind)}
          {@const c = config(k)}
          <article class="tile">
            <button type="button" class="look" aria-label="Add {k.title}" title="Add {k.title}" onclick={() => board.add(k.kind, c)}>
              {#if card}<Preview {k} config={c} {card} />{/if}
              <span class="plus"><Glyph name="plus" size={16} /></span>
            </button>
            <div class="what">
              <b>{k.title}{#if on[k.kind]}<span class="tag">{on[k.kind]} on the board</span>{/if}</b>
              {#if k.about}<p>{k.about}</p>{/if}
            </div>
            {#if k.options?.length}
              <div class="settings">
                {#each k.options as o (o.key)}
                  <select class="field" aria-label={o.label} value={pick(k, o.key)} onchange={(e) => (picks[k.kind] = { ...picks[k.kind], [o.key]: e.currentTarget.value })}>
                    {#each o.choices as ch (ch.value)}<option value={ch.value}>{ch.label}</option>{/each}
                  </select>
                {/each}
              </div>
            {/if}
          </article>
        {/each}
      </div>
    {:else}<p class="none">No card matches.</p>{/each}
  </div>
</div>

<style>
  .scrim { position: fixed; inset: 0; z-index: 46; background: var(--scrim); backdrop-filter: blur(10px); -webkit-backdrop-filter: blur(10px); animation: fade-in var(--med) ease-out; }
  .library {
    position: fixed; z-index: 47; top: calc(var(--header) + 6px); bottom: 14px; left: 50%; translate: -50% 0; width: min(1320px, calc(100vw - 2 * var(--gutter)));
    display: flex; flex-direction: column; background: var(--page); border-radius: var(--r-xl); box-shadow: var(--pop); animation: rise-in var(--med) var(--ease);
  }
  .top { display: flex; align-items: center; gap: 12px; padding: 16px 16px 12px 20px; }
  h2 { flex: none; font-size: var(--title-size); font-weight: var(--title-weight); }
  .top .field { flex: 1; height: 34px; border-radius: var(--control-radius); padding: 0 14px; font-size: var(--t-sm); }
  .close { display: grid; place-items: center; flex: none; width: 32px; height: 32px; padding: 0; border: 0; border-radius: 50%; background: var(--sunken); color: var(--text-2); cursor: pointer; }
  .list { flex: 1; min-height: 0; overflow: auto; padding: 0 20px 20px; overscroll-behavior: contain; }
  h3 { margin: 18px 0 10px; font-size: var(--label-size); font-weight: 500; color: var(--label-color); }
  .gallery { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(300px, 100%), 1fr)); gap: 16px; }
  .tile { display: flex; flex-direction: column; gap: 8px; min-width: 0; }
  .look { position: relative; display: block; padding: 0; border: 0; border-radius: var(--card-radius); background: none; cursor: pointer; text-align: left; color: inherit; }
  .look :global(.preview) { transition: box-shadow var(--fast) ease, scale var(--fast) var(--ease); }
  @media (hover: hover) { .look:hover :global(.preview) { box-shadow: 0 0 0 2px var(--accent); } }
  .look:active :global(.preview) { scale: 0.99; }
  .plus { position: absolute; top: 8px; right: 8px; display: grid; place-items: center; width: 30px; height: 30px; border-radius: 50%; background: var(--accent); color: var(--on-accent);
    box-shadow: 0 4px 14px rgb(0 0 0 / 0.3); opacity: 0; transition: opacity var(--fast) ease; }
  @media (hover: hover) { .look:hover .plus { opacity: 1; } }
  @media (hover: none) { .plus { opacity: 1; } }
  .what b { display: flex; align-items: center; gap: 8px; font-weight: 550; font-size: var(--t-md); }
  .what p { margin-top: 2px; font-size: var(--t-xs); color: var(--text-2); }
  .settings { display: flex; flex-wrap: wrap; gap: 6px; }
  .settings select { width: auto; flex: 1 1 120px; max-width: 100%; height: 30px; border-radius: var(--control-radius); padding: 0 10px; font-size: var(--t-xs); }
  .none { padding: 12px 0; color: var(--text-3); font-size: var(--t-sm); }
</style>
