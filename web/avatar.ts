/** An avatar's colour from the person's ID: the same function and colours as AzaUI's `Avatar` in Swift. */
const colours = ["#c2410c", "#a16207", "#15803d", "#0f766e", "#0369a1", "#4f46e5", "#9333ea", "#be185d"] as const;
export function avatarColour(id: string): string {
  let hash = 2166136261;
  for (const byte of new TextEncoder().encode(id)) hash = Math.imul(hash ^ byte, 16777619) >>> 0;
  return colours[hash % 8]!;
}
