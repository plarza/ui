import { expect, test } from "bun:test";
import { contrast } from "../scripts/colour";
import { css, swift } from "../scripts/tokens";
import tokens from "../tokens.json";

const root = new URL("..", import.meta.url).pathname;
test("the generated files match tokens.json", async () => {
  expect(await Bun.file(root + "Sources/AzaTokens/Tokens.swift").text()).toBe(swift());
  expect(await Bun.file(root + "web/tokens.css").text()).toBe(css());
});

for (const mode of ["light", "dark"] as const) for (const theme of tokens.themes[mode]) {
  const c = theme.colors as Record<string, string>;
  const surfaces = ["main", "raised", "sunken", "float"].map((s) => c[s]!);
  test(`${mode} ${theme.id} reads`, () => {
    const strong = theme.id === "default" || theme.id === "oled" ? 7 : 4.5;
    for (const s of surfaces) {
      expect(contrast(c["fg"]!, s)).toBeGreaterThanOrEqual(strong);
      expect(contrast(c["muted"]!, s)).toBeGreaterThanOrEqual(4.5);
    }
    expect(contrast(c["subtle"]!, c["main"]!)).toBeGreaterThanOrEqual(4.5);
    expect(contrast(c["mine"]!, c["mine-fg"]!)).toBeGreaterThanOrEqual(4.5);
  });
}
