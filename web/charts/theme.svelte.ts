// The page's colours for charts drawn on canvas, read from app.css so they match it, and a signal
// to draw them again when those colours or the font change.

/** The page's colours and type, as they are now. */
export function palette() {
  const s = getComputedStyle(document.documentElement);
  const v = (n: string) => s.getPropertyValue(`--${n}`).trim();
  return {
    surface: v("surface"), raised: v("raised"), text: v("text"), text2: v("text-2"), text3: v("text-3"),
    line: v("line"), grid: v("grid"), accent: v("accent"), gain: v("gain"), loss: v("loss"), news: v("news"), font: v("sans"),
  };
}

/** A hex colour at an opacity, as #rrggbbaa. */
export const alpha = (hex: string, a: number) => hex.slice(0, 7) + Math.round(a * 255).toString(16).padStart(2, "0");

/** Counts each time the page's colours or font change (the app announces it with `restyle()`):
 *  a chart that reads it draws again. */
export const style = $state({ version: 0 });
/** Canvas charts keep the colours and font they were drawn with: tell them to draw again. */
export const restyle = () => style.version++;
