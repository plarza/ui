// The chrome logo as characters, over a whole page, in a few kilobytes and three passes a frame,
// with no three.js: a light renderer for pages that need the logo on screen at once.
//
// 1. The logo: the coarse layout (a .chromelite, CLI `--only lite`), bevelled here (mesh.ts),
//    drawn into a target the size of its box at about 1.6 CSS pixels a sample, shaded as
//    ChromeScene shades it: polished silver reflecting the studio, tone-mapped and in sRGB.
// 2. The cells: one pixel per character cell of the page, each the average of 4 × 8 pixels of the
//    logo, becoming a character from the ramp by its brightness, in its colour; or, where the
//    logo is too dark, a character of the field, a faint noise over the whole page.
// 3. The screen (ascii-page.ts, as is the field): each pixel looks up its cell and the cell's character in an atlas drawn from
//    the glyphs' outlines at the screen's exact cell size, so every character is crisp.
//
// Like terminal renderers (beamterm), the screen pass is one draw of two texture reads a pixel;
// the logo and cells are small, so a frame costs well under a millisecond on a laptop.

import { dome } from './chrome/bevel';
import { bevelAttribute, shape, triangles, type MeshLayout } from './chrome/mesh';
import { loadLite } from './chrome/lite';
import { Motion } from './chrome/motion';
import { matrix, mul, yxz } from './chrome/quat';
import { resolve, type ChromeSettings } from './chrome/settings';
import { HI, LO } from './chrome/range';
import { AsciiPage, program, QUAD, target, type AsciiPageOptions, type Target } from './ascii-page';

export type { Glyphs } from './ascii-page';

export interface AsciiChromeOptions extends AsciiPageOptions {
  /** Where the logo is on the page: a square, in CSS pixels. */
  box: HTMLElement;
  /** The coarse layout's .chromelite, or the layout itself. */
  layout: string | URL | Promise<MeshLayout>;
  /** A studio image, log-encoded grey (AzaUI's studios, or the CLI's). */
  studio: string | URL;
  settings?: Partial<ChromeSettings>;
  /** Below this brightness a cell is the field's. */
  threshold?: number;
  /** The logo's characters this much brighter than the render. */
  gain?: number;
  /** Drag, cursor and gyro. */
  interactive?: boolean;
}

// The vertex carries what ChromeScene's shader reads (mesh.ts bevelAttribute): the distance in
// from the outline, the inward direction and the face; and the dome's slope there.
const VERTEX = `#version 300 es
in vec3 position;
in vec4 bevel;
in vec2 lean;
uniform mat3 rotation;
uniform mat4 projection;
uniform float distance;
out float vD;
out vec3 vG, vZ, vLean, vPosition;
void main() {
  vec3 p = rotation * position;
  vPosition = p;
  vD = bevel.x;
  vG = rotation * vec3(bevel.yz, 0.0);
  vZ = rotation * vec3(0.0, 0.0, bevel.w);
  vLean = rotation * vec3(lean, 0.0);
  gl_Position = projection * vec4(p - vec3(0.0, 0.0, distance), 1.0);
}`;

const SHADE = `#version 300 es
precision highp float;
in float vD;
in vec3 vG, vZ, vLean, vPosition;
uniform sampler2D studio;
uniform bool linear;
uniform float studioWidth, studioLevels, exposure, distance;
uniform float rim, rimWidth, groove, bevelWidth, curve, recess;
out vec4 color;
// The bevel's slope at distance d, as ChromeScene's shader (bevel.ts): (across, up).
vec2 slope(float d) {
  if (d < rim) { float x = rim - d; return vec2(x, sqrt(max(rim * rim - x * x, 0.0))) / rim; }
  float at = d - rim - rimWidth;
  if (at < 0.0) return vec2(0.0, 1.0);
  if (at < groove) return vec2(-at, sqrt(max(groove * groove - at * at, 0.0))) / groove;
  at -= groove;
  if (at < bevelWidth) {
    float t = max(at / bevelWidth, 1e-6);
    return normalize(vec2(-(recess - groove) * curve * pow(t, curve - 1.0) / bevelWidth, 1.0));
  }
  return vec2(0.0, 1.0);
}
vec3 neutral(vec3 c) {
  c *= exposure;
  float x = min(c.r, min(c.g, c.b));
  c -= x < 0.08 ? x - 6.25 * x * x : 0.04;
  float peak = max(c.r, max(c.g, c.b));
  if (peak < 0.76) return c;
  float d = 0.24, top = 1.0 - d * d / (peak + d - 0.76);
  c *= top / peak;
  return mix(c, vec3(top), 1.0 - 1.0 / (0.15 * (peak - top) + 1.0));
}
vec3 srgb(vec3 c) { return mix(12.92 * c, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }
void main() {
  // Per pixel, averaged over what the pixel covers, so the rim and groove never facet or step.
  float w = fwidth(vD);
  vec2 s = slope(vD - 0.375 * w) + slope(vD - 0.125 * w) + slope(vD + 0.125 * w) + slope(vD + 0.375 * w);
  vec3 n = normalize(-s.x * vG + s.y * (vZ - vLean));
  vec3 v = normalize(vec3(0.0, 0.0, distance) - vPosition);
  vec3 r = reflect(-v, n);
  // The studio as three.js maps an equirectangular panorama, blurred as much as a pixel spans.
  vec2 uv = vec2(atan(r.z, r.x) * 0.1591549 + 0.5, asin(clamp(r.y, -1.0, 1.0)) * 0.3183099 + 0.5);
  float spread = max(length(dFdx(r)), length(dFdy(r))) * studioWidth * 0.1591549;
  // Three-quarters of a level more: ChromeScene's PMREM softens a polished (0.03) metal that much.
  float level = clamp(log2(max(spread, 1.0)) + 0.75, 0.0, studioLevels);
  float stored = textureLod(studio, uv, level).r;
  float light = linear ? stored : exp2(${LO.toFixed(1)} + stored * ${(HI - LO).toFixed(1)});
  // Metal with the colour 0.9: Fresnel toward white at grazing angles.
  float f = 0.9 + 0.1 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
  color = vec4(srgb(clamp(neutral(vec3(light * f)), 0.0, 1.0)), 1.0);
}`;

// A studio's log₂ brightness, stored in a byte, to light.
const DECODE = `#version 300 es
precision highp float;
uniform sampler2D logs;
out vec4 color;
void main() { color = vec4(exp2(${LO.toFixed(1)} + texelFetch(logs, ivec2(gl_FragCoord.xy), 0).r * ${(HI - LO).toFixed(1)}), 0.0, 0.0, 1.0); }`;

const CELLS = `#version 300 es
precision highp float;
uniform highp sampler2D logo, field;
uniform vec4 box;
uniform vec2 cell;
uniform float threshold, gain, levels;
out vec4 color;
void main() {
  // The cell's light over black: a cell is about 4 x 8 of the logo's pixels, read four at a time
  // by the texture's filtering.
  vec2 scale = cell / box.zw, at = floor(gl_FragCoord.xy) * scale - box.xy / box.zw;
  vec3 c = vec3(0.0);
  if (all(greaterThan(at + scale, vec2(0.0))) && all(lessThan(at, vec2(1.0)))) {
    for (int y = 0; y < 4; y++) for (int x = 0; x < 2; x++) {
      vec2 p = at + (vec2(x, y) + 0.5) / vec2(2.0, 4.0) * scale;
      if (all(greaterThanEqual(p, vec2(0.0))) && all(lessThan(p, vec2(1.0)))) c += textureLod(logo, vec2(p.x, 1.0 - p.y), 0.0).rgb;
    }
    c /= 8.0;
  }
  float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
  if (l >= threshold) color = vec4(min(c * gain, 1.0), min(floor(l * levels), levels - 1.0) / 255.0);
  else color = texelFetch(field, ivec2(gl_FragCoord.xy), 0);
}`;

export class AsciiChrome {
  /** Settles once the first frame is on the canvas. */
  readonly ready: Promise<void>;
  private page: AsciiPage;
  private gl: WebGL2RenderingContext;
  private settings: ChromeSettings;
  private motion = new Motion();
  /** Where the box is, read when the page resizes: never in a frame. */
  private boxRect = new DOMRect();
  private frame = 0;
  private stopped = false;
  private cleanup: (() => void)[] = [];

  constructor(private o: AsciiChromeOptions) {
    this.page = new AsciiPage(o);
    this.gl = this.page.gl;
    this.settings = resolve(o.settings);
    this.ready = this.start();
  }

  dispose() {
    this.stopped = true;
    cancelAnimationFrame(this.frame);
    for (const f of this.cleanup) f();
  }

  private async start() {
    const { gl, o, page } = this;
    // Flipped as it decodes (WebGL ignores UNPACK_FLIP_Y for bitmaps), so the bottom row is v = 0, as three.js has it.
    const studioBitmap = fetch(o.studio).then((r) => r.blob()).then((b) => createImageBitmap(b, { colorSpaceConversion: 'none', premultiplyAlpha: 'none', imageOrientation: 'flipY' }));
    const layout = typeof o.layout === 'string' || o.layout instanceof URL ? loadLite(o.layout) : o.layout;

    // Programs compile while the files arrive.
    const attributes = ['position', 'bevel', 'lean'];
    const shade = program(gl, VERTEX, SHADE, attributes), cells = program(gl, QUAD, CELLS), decode = program(gl, QUAD, DECODE);

    // The mesh: positions and normals from the bevel, the front, back and walls.
    const l = await layout;
    const { position } = shape(l, this.settings);
    const index = triangles(l);
    const vao = gl.createVertexArray();
    gl.bindVertexArray(vao);
    for (const [name, data, size] of [['position', position, 3], ['bevel', bevelAttribute(l), 4], ['lean', leanAttribute(l, this.settings), 2]] as const) {
      const buffer = gl.createBuffer();
      gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
      gl.bufferData(gl.ARRAY_BUFFER, data, gl.STATIC_DRAW);
      const at = attributes.indexOf(name);
      gl.enableVertexAttribArray(at);
      gl.vertexAttribPointer(at, size, gl.FLOAT, false, 0, 0);
    }
    const elements = gl.createBuffer();
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, elements);
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, index, gl.STATIC_DRAW);
    gl.bindVertexArray(null);

    // The studio: its log brightness in one channel, with mipmaps to blur by.
    const bitmap = await studioBitmap;
    const studio = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, studio);
    gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, gl.RED, gl.UNSIGNED_BYTE, bitmap);
    gl.generateMipmap(gl.TEXTURE_2D);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    const studioWidth = bitmap.width, studioLevels = Math.floor(Math.log2(bitmap.width));
    bitmap.close();
    // Blurring averages what is stored: logs average darker than light does, dimming the highlights
    // in every blurred reflection. So, where the GPU can render half floats, decode it to light first.
    let linear = false, studioTexture = studio;
    if (gl.getExtension('EXT_color_buffer_float')) {
      const light = gl.createTexture()!;
      gl.bindTexture(gl.TEXTURE_2D, light);
      gl.texStorage2D(gl.TEXTURE_2D, studioLevels + 1, gl.R16F, studioWidth, studioWidth / 2);
      const fb = gl.createFramebuffer();
      gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, light, 0);
      if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE) {
        gl.useProgram(decode.use());
        gl.activeTexture(gl.TEXTURE0);
        gl.bindTexture(gl.TEXTURE_2D, studio);
        page.pass({ framebuffer: fb, width: studioWidth, height: studioWidth / 2 });
        gl.bindTexture(gl.TEXTURE_2D, light);
        gl.generateMipmap(gl.TEXTURE_2D);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.deleteTexture(studio);
        studioTexture = light;
        linear = true;
      } else gl.deleteTexture(light);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.deleteFramebuffer(fb);
    }

    const settings = this.settings, rest = yxz(settings.pitch * (Math.PI / 180), settings.yaw * (Math.PI / 180));
    const fov = (settings.fov * Math.PI) / 180, distance = 0.6 / settings.scale / Math.sin(fov / 2);
    let rotation = matrix(rest);

    // What only a resize changes: the canvas and its cells, the logo's target, the uniforms.
    let logo: Target | undefined;
    const size = () => {
      page.resize();
      const box = (this.boxRect = o.box.getBoundingClientRect());
      const side = Math.max(16, Math.round(box.width / 1.6));
      logo = target(gl, side, side, true, logo);
      gl.useProgram(cells.use());
      gl.uniform1i(cells.at('logo'), 0);
      gl.uniform1i(cells.at('field'), 1);
      gl.uniform4f(cells.at('box'), box.left, box.top, box.width, box.height);
      gl.uniform2f(cells.at('cell'), page.cellPixels[0] / page.ratio, page.cellPixels[1] / page.ratio);
      gl.uniform1f(cells.at('threshold'), o.threshold ?? 0.08);
      gl.uniform1f(cells.at('gain'), o.gain ?? 1.25);
      gl.uniform1f(cells.at('levels'), o.ramp.length);
      draw();
    };
    gl.useProgram(shade.use());
    gl.uniformMatrix4fv(shade.at('projection'), false, perspective(fov, 1, distance / 10, distance * 10));
    gl.uniform1i(shade.at('studio'), 0);
    gl.uniform1i(shade.at('linear'), linear ? 1 : 0);
    for (const [name, value] of Object.entries({
      distance, studioWidth, studioLevels, exposure: settings.exposure,
      rim: Math.min(settings.rimRadius, settings.depth / 2), rimWidth: settings.rimWidth, groove: settings.groove,
      bevelWidth: settings.bevelWidth, curve: 1 + settings.bevelCurve, recess: settings.recess,
    })) gl.uniform1f(shade.at(name), value);

    const draw = () => {
      if (!logo) return;
      // 1. The logo.
      gl.bindFramebuffer(gl.FRAMEBUFFER, logo.framebuffer);
      gl.viewport(0, 0, logo.width, logo.height);
      gl.clearColor(0, 0, 0, 0);
      gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      gl.enable(gl.DEPTH_TEST);
      gl.enable(gl.CULL_FACE);
      gl.useProgram(shade.use());
      gl.uniformMatrix3fv(shade.at('rotation'), false, rotation);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, studioTexture);
      gl.bindVertexArray(vao);
      gl.drawElements(gl.TRIANGLES, index.length, gl.UNSIGNED_INT, 0);
      gl.disable(gl.DEPTH_TEST);
      gl.disable(gl.CULL_FACE);
      // Nothing reads its depth again: a tiled GPU need not store it.
      gl.invalidateFramebuffer(gl.FRAMEBUFFER, [gl.DEPTH_ATTACHMENT]);

      // 2. The cells, and 3. the screen.
      gl.useProgram(cells.use());
      gl.activeTexture(gl.TEXTURE1);
      gl.bindTexture(gl.TEXTURE_2D, page.field);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, logo.texture);
      page.draw();
    };

    size();
    let resizing = 0;
    const onResize = () => { cancelAnimationFrame(resizing); resizing = requestAnimationFrame(size); };
    addEventListener('resize', onResize);
    this.cleanup.push(() => removeEventListener('resize', onResize));
    if (o.interactive !== false) this.listen();

    let last = performance.now();
    const tick = (now: number) => {
      if (this.stopped) return;
      this.frame = requestAnimationFrame(tick);
      const dt = (now - last) / 1000;
      last = now;
      // Swaying, it moves every frame; otherwise only while something moves it.
      if (!settings.sway && !this.motion.moving) return;
      rotation = matrix(mul(this.motion.step(dt, settings), rest));
      draw();
    };
    this.frame = requestAnimationFrame(tick);
  }

  /** The cursor leans it, a drag on the logo spins it, the phone's tilt leans it. */
  private listen() {
    const { o, motion, settings } = this;
    const inside = (e: PointerEvent) => {
      const r = this.boxRect;
      return e.clientX >= Math.max(0, r.left) && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
    };
    let dragging: { x: number; y: number } | undefined;
    let askedForMotion = false;
    const move = (e: PointerEvent) => {
      const r = this.boxRect;
      if (e.pointerType === 'mouse') motion.pointer((e.clientX - (r.left + r.width / 2)) / (innerWidth / 2), (e.clientY - (r.top + r.height / 2)) / (innerHeight / 2), settings);
      if (dragging) {
        motion.drag(e.clientX - dragging.x, e.clientY - dragging.y, Math.min(r.width, r.height));
        dragging = { x: e.clientX, y: e.clientY };
      } else o.canvas.style.cursor = inside(e) ? 'grab' : '';
    };
    const down = (e: PointerEvent) => {
      if (!inside(e)) return;
      o.canvas.setPointerCapture(e.pointerId);
      o.canvas.style.cursor = 'grabbing';
      dragging = { x: e.clientX, y: e.clientY };
      motion.start();
      // iOS only lets a page read the gyro after asking, from a tap.
      const D = DeviceOrientationEvent as unknown as { requestPermission?: () => Promise<string> };
      if (!askedForMotion && D.requestPermission) { askedForMotion = true; D.requestPermission().catch(() => {}); }
    };
    const up = () => {
      if (!dragging) return;
      dragging = undefined;
      o.canvas.style.cursor = 'grab';
      motion.end();
    };
    const left = () => motion.pointerLeft();
    const tilt = (e: DeviceOrientationEvent) => { if (e.beta !== null && e.gamma !== null) motion.gyro(e.beta, e.gamma, settings); };
    addEventListener('pointermove', move);
    o.canvas.addEventListener('pointerdown', down);
    addEventListener('pointerup', up);
    addEventListener('pointercancel', up);
    document.documentElement.addEventListener('pointerleave', left);
    addEventListener('deviceorientation', tilt);
    this.cleanup.push(() => {
      removeEventListener('pointermove', move);
      o.canvas.removeEventListener('pointerdown', down);
      removeEventListener('pointerup', up);
      removeEventListener('pointercancel', up);
      document.documentElement.removeEventListener('pointerleave', left);
      removeEventListener('deviceorientation', tilt);
    });
  }
}

/** Per vertex, the dome's slope (bevel.ts dome), which leans the bevel's normal; none on the walls. */
function leanAttribute(l: MeshLayout, s: ChromeSettings) {
  const n = l.x.length, out = new Float32Array((position(l) / 3) * 2);
  for (let i = 0; i < n; i++) {
    const [, dx, dy] = dome(l.u[i], l.ux[i], l.uy[i], s);
    out[2 * i] = out[2 * (n + i)] = dx;
    out[2 * i + 1] = out[2 * (n + i) + 1] = dy;
  }
  return out;
}

/** How many floats of position the mesh has: front, back, and both rows of every wall. */
function position(l: MeshLayout) {
  let walls = 0;
  for (let i = 1; i < l.loops.length; i += 2) walls += l.loops[i];
  return (2 * l.x.length + 2 * walls) * 3;
}

function perspective(fov: number, aspect: number, near: number, far: number) {
  const f = 1 / Math.tan(fov / 2), nf = 1 / (near - far);
  return new Float32Array([f / aspect, 0, 0, 0, 0, f, 0, 0, 0, 0, (far + near) * nf, -1, 0, 0, 2 * far * near * nf, 0]);
}
