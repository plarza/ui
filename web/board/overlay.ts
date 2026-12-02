// What is open over the page: a sheet, a fullscreen card, a dialog. Only the topmost answers
// Escape, and the page under them doesn't scroll.
// Plain, not reactive: layers are opened from effects, which mustn't read what they write.
const stack: { ids: number[] } = { ids: [] };
let next = 1;

/** Opens a layer until the returned function is called: for an $effect. */
export function layer(onEscape: () => void) {
  const id = next++;
  stack.ids.push(id);
  const key = (e: KeyboardEvent) => {
    // A native modal dialog over everything takes its own Escape.
    if (e.key === "Escape" && stack.ids.at(-1) === id && !document.querySelector("dialog:modal")) { e.preventDefault(); e.stopImmediatePropagation(); onEscape(); }
  };
  window.addEventListener("keydown", key, true);
  const overflow = document.documentElement.style.overflow;
  document.documentElement.style.overflow = "hidden";
  return () => {
    window.removeEventListener("keydown", key, true);
    stack.ids = stack.ids.filter((x) => x !== id);
    if (!stack.ids.length) document.documentElement.style.overflow = overflow;
  };
}

