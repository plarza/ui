<script lang="ts">
  import Glyph from "./Glyph.svelte";
  import type { Board, Kind } from "./state.svelte.ts";
  import { layer } from "./overlay.ts";

  // The board's library: every kind of card it offers, by group, each with what it shows. Adding
  // one asks for its settings first (which host, which service), so a kind can be on the board
  // more than once, each card showing something of its own.
  let { board }: { board: Board } = $props();
  let query = $state("");
  const picks = $state<Record<string, Record<string, string>>>({});
  $effect(() => layer(() => (board.adding = false)));
  const kinds = $derived((board.library ?? []).filter((k) => !query || `${k.title} ${k.about ?? ""} ${k.group ?? ""}`.toLowerCase().includes(query.toLowerCase())));
  const groups = $derived([...new Set(kinds.map((k) => k.group ?? "Cards"))]);
  const on = $derived(new Set(Object.values(board.items).map((i) => i.kind)));
  const pick = (k: Kind, key: string) => picks[k.kind]?.[key] ?? k.options?.find((o) => o.key === key)?.choices[0]?.value ?? "";
  function add(k: Kind) {
    const config = k.options?.length ? Object.fromEntries(k.options.map((o) => [o.key, pick(k, o.key)])) : undefined;
    board.add(k.kind, config);
  }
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
      <div class="kinds">
        {#each kinds.filter((k) => (k.group ?? "Cards") === group) as k (k.kind)}
          <div class="kind">
            <div class="what">
              <b>{k.title}{#if on.has(k.kind)}<span class="tag">on the board</span>{/if}</b>
              {#if k.about}<p>{k.about}</p>{/if}
            </div>
            <div class="do">
              {#each k.options ?? [] as o (o.key)}
                <select class="field" aria-label={o.label} value={pick(k, o.key)} onchange={(e) => (picks[k.kind] = { ...picks[k.kind], [o.key]: e.currentTarget.value })}>
                  {#each o.choices as c (c.value)}<option value={c.value}>{c.label}</option>{/each}
                </select>
              {/each}
              <button type="button" class="ghost primary" onclick={() => add(k)}><Glyph name="plus" size={13} />Add</button>
            </div>
          </div>
        {/each}
      </div>
    {:else}<p class="none">No card matches.</p>{/each}
  </div>
</div>

<style>
  .scrim { position: fixed; inset: 0; z-index: 46; background: var(--scrim); backdrop-filter: blur(10px); -webkit-backdrop-filter: blur(10px); animation: fade-in var(--med) ease-out; }
  .library {
    position: fixed; z-index: 47; top: calc(var(--header) + 6px); bottom: 14px; left: 50%; translate: -50% 0; width: min(760px, calc(100vw - 2 * var(--gutter)));
    display: flex; flex-direction: column; background: var(--card-fill-bg, var(--surface)); border-radius: var(--r-xl); box-shadow: var(--pop); animation: rise-in var(--med) var(--ease);
  }
  .top { display: flex; align-items: center; gap: 12px; padding: 16px 16px 12px var(--card-pad); }
  h2 { flex: none; font-size: var(--title-size); font-weight: var(--title-weight); }
  .top .field { flex: 1; height: 34px; border-radius: var(--control-radius); padding: 0 14px; font-size: var(--t-sm); }
  .close { display: grid; place-items: center; flex: none; width: 32px; height: 32px; padding: 0; border: 0; border-radius: 50%; background: var(--sunken); color: var(--text-2); cursor: pointer; }
  .list { flex: 1; min-height: 0; overflow: auto; padding: 0 var(--card-pad) var(--card-pad); overscroll-behavior: contain; }
  h3 { margin: 14px 0 6px; font-size: var(--label-size); font-weight: 500; color: var(--label-color); }
  .kinds { display: grid; }
  .kind { display: flex; align-items: center; gap: 14px; padding: 10px 0; border-top: 1px solid var(--grid); }
  .what { flex: 1; min-width: 0; }
  .what b { display: flex; align-items: center; gap: 8px; font-weight: 550; }
  .what p { margin-top: 2px; font-size: var(--t-xs); color: var(--text-2); }
  .do { display: flex; flex: none; align-items: center; gap: 6px; }
  .do select { width: auto; max-width: 160px; height: 30px; border-radius: var(--control-radius); padding: 0 10px; font-size: var(--t-xs); }
  .do .ghost { height: 30px; padding: 0 14px; font-size: var(--t-sm); }
  .primary { background: var(--accent); color: var(--on-accent); }
  .none { padding: 12px 0; color: var(--text-3); font-size: var(--t-sm); }
  @media (max-width: 600px) { .kind { flex-direction: column; align-items: stretch; } .do { flex-wrap: wrap; } }
</style>
