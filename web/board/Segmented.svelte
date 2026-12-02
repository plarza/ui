<script lang="ts" generics="T extends string | boolean">
  import type { Snippet } from "svelte";

  // A row of choices in a grey well, the one picked in ink: 1H / 1D / All, AUD / USD. `short` is
  // what a choice shows when its name is longer (1D for Day); its name is still what it is called.
  let { options, value, onpick, label, size = "sm", item }: {
    options: { value: T; label: string; short?: string; title?: string }[]; value: T; onpick: (v: T) => void; label: string;
    size?: "xs" | "sm" | "md"; item?: Snippet<[{ value: T; label: string }]>;
  } = $props();
</script>

<span class="seg {size}" role="group" aria-label={label}>
  {#each options as o (String(o.value))}
    <button type="button" aria-pressed={o.value === value} aria-label={o.short || item ? o.label : undefined} class:on={o.value === value} title={o.title} onclick={() => onpick(o.value)}>
      {#if item}{@render item(o)}{:else}{o.short ?? o.label}{/if}
    </button>
  {/each}
</span>

<style>
  .seg { display: inline-flex; flex: none; gap: 2px; padding: 2px; border-radius: var(--control-radius); background: var(--sunken); }
  button {
    display: inline-flex; align-items: center; justify-content: center; gap: 5px;
    height: 22px; padding: 0 9px; border: 0; border-radius: var(--control-radius); background: none;
    color: var(--text-2); font-size: var(--t-xs); font-weight: 500; letter-spacing: 0.01em; white-space: nowrap;
    transition: color var(--fast) ease, background-color var(--fast) ease, scale var(--fast) var(--ease);
  }
  .xs button { height: 20px; padding: 0 8px; font-size: var(--t-2xs); }
  .md button { height: 28px; padding: 0 12px; font-size: var(--t-sm); }
  @media (hover: hover) { button:not(.on):hover { color: var(--text); } }
  button:active { scale: 0.96; }
  button.on { background: var(--accent); color: var(--on-accent); }
  @media (pointer: coarse) { button { height: 30px; } .xs button { height: 26px; } }
</style>
