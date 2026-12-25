/** tokens.json -> Sources/AzaTokens/Tokens.swift and web/tokens.css. `bun scripts/tokens.ts`; `--check` only compares. */
import json from "../tokens.json";

type Theme = { id: string; name: string; colors: Record<string, string> };
type Spring = { ms: number; bounce: number };
const { space, time, motion, shape, accents, type, measure, system, themes } = json as { accents: { name: string; hex: string }[]; type: Record<"finger" | "pointer", Record<string, { size: number; weight: number }>>; measure: Record<"finger" | "pointer", Record<string, number>>; space: Record<string, number>; time: Record<string, number>; motion: Record<string, Spring>; shape: Record<string, number>; system: Record<'light' | 'dim' | 'dark', Record<string, string>>; themes: { light: Theme[]; dark: Theme[] } };
const names = Object.keys(themes.light[0]!.colors).concat("accent-fg").filter((n, i, all) => all.indexOf(n) === i);
const camel = (s: string) => s.replace(/-(\w)/g, (_, c: string) => c.toUpperCase());
/** The spring as CSS: where SwiftUI's `Spring(duration:bounce:)` is at 65 moments, and how long until it rests. */
export function linear({ ms, bounce }: Spring): { easing: string; ms: number } {
  const zeta = 1 - bounce, w = (2 * Math.PI) / (ms / 1000), wd = w * Math.sqrt(Math.max(0, 1 - zeta * zeta));
  const at = (t: number) => (zeta >= 1 ? 1 - Math.exp(-w * t) * (1 + w * t) : 1 - Math.exp(-zeta * w * t) * (Math.cos(wd * t) + ((zeta * w) / wd) * Math.sin(wd * t)));
  let end = 0;
  for (let t = 0; t < 4; t += 0.001) if (Math.abs(1 - at(t)) > 0.001) end = t;
  const points = Array.from({ length: 65 }, (_, i) => (i === 64 ? 1 : Number(at((end * i) / 64).toFixed(4))));
  return { easing: `linear(${points.join(", ")})`, ms: Math.round(end * 1000) };
}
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

/// Corners. A shape inside another is rounder by nothing and smaller by the gap between them.
public enum Corner {
${Object.entries(shape).map(([k, v]) => `    public static let ${k}: Double = ${v}`).join("\n")}
}

/// The colours an app can be given, in the order they're offered. The first is black on light and white on dark.
public enum Accents {
    public static let all = [(hex: "FFFFFF", name: "Black and white"), ${accents.map((a) => `(hex: "${a.hex.slice(1).toUpperCase()}", name: "${a.name}")`).join(", ")}]
}

/// Sizes for a pointer; a finger's are iOS's own text styles, which grow with the text size.
public enum PointerType {
${Object.entries(type.pointer).map(([k, v]) => `    public static let ${k} = (size: ${v.size.toFixed(1)}, bold: ${v.weight >= 700}, semibold: ${v.weight === 600})`).join("\n")}
}

/// What rows, cards and pages measure, for a finger and for a pointer.
public enum Measures {
${Object.keys(measure.finger).map((k) => `    public static let ${k} = (finger: ${measure.finger[k]!.toFixed(1)}, pointer: ${measure.pointer[k]!.toFixed(1)})`).join("\n")}
}

/// The springs everything moves with: how long, and how far past.
public enum Springs {
${Object.entries(motion).map(([k, v]) => `    public static let ${k} = (duration: ${v.ms / 1000}, bounce: ${v.bounce.toFixed(2)})`).join("\n")}
}

/// The colours a page is made of: light; dim, the Mac's and the web's dark; and dark, on black.
public struct SystemPalette: Hashable, Sendable {
    public var ${Object.keys(system.light).join(", ")}: RGBA
    public init(${Object.keys(system.light).map((k) => `${k}: RGBA`).join(", ")}) { ${Object.keys(system.light).map((k) => `self.${k} = ${k}`).join("; ")} }
${(["light", "dim", "dark"] as const).map((m) => `    public static let ${m} = SystemPalette(${Object.entries(system[m]).map(([k, v]) => `${k}: RGBA(${rgba(v)})`).join(", ")})`).join("\n")}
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
${Object.entries(shape).map(([k, v]) => `  --corner-${k}: ${v}px;`).join("\n")}
${Object.entries(motion).map(([k, v]) => { const l = linear(v); return `  --motion-${k}: ${l.ms}ms ${l.easing};`; }).join("\n")}
}
:root { color-scheme: light dark;
${Object.keys(system.light).map((k) => `  --aza-${k}: light-dark(${system.light[k]}, ${system.dim[k]});`).join("\n")}
}
:root[data-oled] {
${Object.keys(system.light).map((k) => `  --aza-${k}: light-dark(${system.light[k]}, ${system.dark[k]});`).join("\n")}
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
