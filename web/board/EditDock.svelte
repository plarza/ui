<script lang="ts">
  import Glyph from "./Glyph.svelte";
  import { editor } from "./state.svelte.ts";

  // While a board is being arranged: its presets, and the ways out. A preset or Reset over changes
  // made by hand asks first.
  const b = $derived(editor.board);
</script>

{#if b?.editing}
  <div class="dock" role="toolbar" aria-label="Layout">
    {#if b.confirming}
      <span class="ask">{b.confirming === "reset" ? "Go back to the page's own layout and forget yours?" : `Switch to ${b.confirming}? It replaces what you've arranged.`}</span>
      <button class="ghost primary" onclick={() => (b.confirming === "reset" ? b.reset() : b.apply(b.confirming!))}>{b.confirming === "reset" ? "Reset" : "Switch"}</button>
      <button class="ghost" onclick={() => (b.confirming = null)}>Keep mine</button>
    {:else}
      {#if b.names.length > 1}
        <span class="presets" role="group" aria-label="Preset layouts">
          {#each b.names as name (name)}<button aria-pressed={b.current === name} class:on={b.current === name} onclick={() => b.choose(name)}>{name}</button>{/each}
        </span>
        <i class="sep"></i>
      {/if}
      {#if b.library}<button class="ghost" onclick={() => (b.adding = true)} disabled={b.saving}><Glyph name="plus" size={13} />Add card</button><i class="sep"></i>{/if}
      {#if b.failed}<span class="failed" role="alert">{b.failed}</span>{/if}
      <button class="ghost" onclick={() => b.choose("reset")} disabled={b.saving}><Glyph name="reset" size={13} />Reset</button>
      <button class="ghost" onclick={() => b.cancel()} disabled={b.saving}>Cancel</button>
      <button class="ghost primary" onclick={() => b.save()} disabled={b.saving}><Glyph name="check" size={13} />{b.saving ? "Saving…" : "Done"}</button>
    {/if}
  </div>
{/if}

<style>
  .dock { position: fixed; left: 50%; bottom: calc(20px + env(safe-area-inset-bottom, 0px)); z-index: 45; transform: translateX(-50%);
    display: flex; align-items: center; gap: 6px; padding: 7px; border-radius: var(--r-pill); white-space: nowrap;
    background: var(--glass); backdrop-filter: blur(24px) saturate(1.6); -webkit-backdrop-filter: blur(24px) saturate(1.6); box-shadow: var(--pop);
    animation: dock-in var(--med) var(--ease); }
  @keyframes dock-in { from { opacity: 0; transform: translate(-50%, 12px); } }
  .dock .ghost { height: 34px; padding: 0 16px; font-size: var(--t-md); }
  .presets { display: inline-flex; gap: 2px; padding: 3px; border-radius: var(--r-pill); background: var(--well); box-shadow: var(--well-edge); }
  .presets button { height: 28px; padding: 0 14px; border: 0; border-radius: var(--r-pill); background: none; color: var(--text-2); font-size: var(--t-md); font-weight: 500; transition: color var(--fast) ease, background-color var(--fast) ease; }
  @media (hover: hover) { .presets button:not(.on):hover { color: var(--text); } }
  .presets button.on { background: var(--chip); color: var(--text); box-shadow: var(--chip-edge); }
  .sep { width: 1px; height: 20px; background: var(--line); margin: 0 4px; }
  .ask { padding: 0 8px 0 14px; font-size: var(--t-md); }
  .failed { padding: 0 6px; color: var(--loss); font-size: var(--t-sm); }
</style>
