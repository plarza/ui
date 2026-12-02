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
      <button class="ghost yes" onclick={() => (b.confirming === "reset" ? b.reset() : b.apply(b.confirming!))}>{b.confirming === "reset" ? "Reset" : "Switch"}</button>
      <button class="ghost" onclick={() => (b.confirming = null)}>Keep mine</button>
    {:else}
      {#if b.names.length > 1}
        <span class="presets" role="group" aria-label="Preset layouts">
          {#each b.names as name (name)}<button aria-pressed={b.current === name} class:on={b.current === name} onclick={() => b.choose(name)}>{name}</button>{/each}
        </span>
        <i class="sep"></i>
      {/if}
      {#if b.failed}<span class="failed" role="alert">{b.failed}</span>{/if}
      <button class="ghost" onclick={() => b.choose("reset")} disabled={b.saving}><Glyph name="reset" size={13} />Reset</button>
      <button class="ghost" onclick={() => b.cancel()} disabled={b.saving}>Cancel</button>
      <button class="ghost yes" onclick={() => b.save()} disabled={b.saving}><Glyph name="check" size={13} />{b.saving ? "Saving…" : "Done"}</button>
    {/if}
  </div>
{/if}

<style>
  .dock { position: fixed; left: 50%; bottom: calc(20px + env(safe-area-inset-bottom, 0px)); z-index: 45; transform: translateX(-50%);
    display: flex; align-items: center; gap: 6px; padding: 6px; border-radius: var(--r-pill); white-space: nowrap;
    background: var(--glass); backdrop-filter: blur(20px) saturate(1.6); -webkit-backdrop-filter: blur(20px) saturate(1.6); box-shadow: var(--pop);
    animation: dock-in var(--med) var(--ease); }
  @keyframes dock-in { from { opacity: 0; transform: translate(-50%, 12px); } }
  .dock .ghost { height: 30px; padding: 0 14px; font-size: var(--t-sm); }
  .yes { background: var(--accent); color: var(--on-accent); }
  @media (hover: hover) { .dock .yes:hover { background: var(--accent); color: var(--on-accent); opacity: 0.88; } }
  .presets { display: inline-flex; gap: 2px; padding: 2px; border-radius: var(--r-pill); background: var(--sunken); }
  .presets button { height: 26px; padding: 0 13px; border: 0; border-radius: var(--r-pill); background: none; color: var(--text-2); font-size: var(--t-sm); font-weight: 500; }
  .presets button.on { background: var(--raised); color: var(--text); box-shadow: var(--edge); }
  .sep { width: 1px; height: 20px; background: var(--line); margin: 0 2px; }
  .ask { padding: 0 8px 0 12px; font-size: var(--t-sm); }
  .failed { padding: 0 6px; color: var(--loss); font-size: var(--t-sm); }
</style>
