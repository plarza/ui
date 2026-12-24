/** tokens.json -> Sources/AzaTokens/Tokens.swift and web/tokens.css. `bun scripts/tokens.ts`; `--check` only compares. */
import json from "../tokens.json";

type Theme = { id: string; name: string; colors: Record<string, string> };
const { space, time, themes } = json as { space: Record<string, number>; time: Record<string, number>; themes: { light: Theme[]; dark: Theme[] } };
const names = Object.keys(themes.light[0]!.colors).concat("accent-fg").filter((n, i, all) => all.indexOf(n) === i);
const camel = (s: string) => s.replace(/-(\w)/g, (_, c: string) => c.toUpperCase());
const rgba = (hex: string) => "0x" + (hex.length === 7 ? hex.slice(1) + "ff" : hex.slice(1)).toUpperCase();

export function swift(): string {
  const palette = (t: Theme, dark: boolean) =>
    `        Theme(id: "${t.id}", name: "${t.name}", isDark: ${dark}, palette: Palette(${names.map((n) => `${camel(n)}: ${t.colors[n] ? `RGBA(${rgba(t.colors[n]!)})` : "nil"}`).join(", ")})),`;
  return `// Made from tokens.json by scripts/tokens.ts. Do not edit.

/// The colours a theme fills.
public struct Palette: Hashable, Sendable {
${names.map((n) => `    public let ${camel(n)}: RGBA${n === "accent-fg" ? "?" : ""}`).join("\n")}
}

public extension Theme {
    static let light: [Theme] = [
${themes.light.map((t) => palette(t, false)).join("\n")}
    ]
    static let dark: [Theme] = [
${themes.dark.map((t) => palette(t, true)).join("\n")}
    ]
}

/// Points between things.
public enum Space {
${Object.entries(space).map(([k, v]) => `    public static let ${k}: Double = ${v}`).join("\n")}
}

/// Seconds a change takes.
public enum Time {
${Object.entries(time).map(([k, v]) => `    public static let ${k}: Double = ${v / 1000}`).join("\n")}
}
`;
}

export function css(): string {
  const fill = (t: Theme) => Object.entries(t.colors).map(([n, v]) => `  --${n}: ${v};`).join("\n");
  const block = (mode: "light" | "dark") => themes[mode].map((t) => `:root[data-mode="${mode}"]${t.id === "default" ? "" : `[data-${mode}="${t.id}"]`} {\n  color-scheme: ${mode};\n${fill(t)}\n}`).join("\n");
  return `/* Made from tokens.json by scripts/tokens.ts. Do not edit.
   The page sets data-mode to light or dark, and data-light and data-dark to a theme. */
@theme inline {
${names.map((n) => `  --color-${n}: var(--${n}${n === "accent-fg" ? ", #ffffff" : ""});`).join("\n")}
${Object.entries(space).map(([k, v]) => `  --spacing-${k}: ${v}px;`).join("\n")}
${Object.entries(time).map(([k, v]) => `  --time-${k}: ${v}ms;`).join("\n")}
}
${block("light")}
${block("dark")}
`;
}

if (import.meta.main) {
  const root = new URL("..", import.meta.url).pathname;
  for (const [path, text] of [["Sources/AzaTokens/Tokens.swift", swift()], ["web/tokens.css", css()]] as const) {
    if (process.argv.includes("--check")) {
      if ((await Bun.file(root + path).text()) !== text) throw new Error(`${path} is stale: bun scripts/tokens.ts`);
    } else await Bun.write(root + path, text);
  }
}
