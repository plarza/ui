// A page of cards an account arranges: moved, resized, kept, and each opened to fill the screen.
export { default as Board } from "./Board.svelte";
export { default as Card } from "./Card.svelte";
export { default as EditDock } from "./EditDock.svelte";
export { default as Segmented } from "./Segmented.svelte";
export { default as IconButton } from "./IconButton.svelte";
export { default as Library } from "./Library.svelte";
export { Board as BoardState, COLS, ROW, WIDE, editor, settle, useBoard, provideBoard } from "./state.svelte.ts";
export type { BoardLayout, Cell, Item, Items, Kind, Layout, LayoutStore, Presets, Rect } from "./state.svelte.ts";
export { layer } from "./overlay.ts";
