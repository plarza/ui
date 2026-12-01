// A page drawn as one grid of characters: what AsciiChrome and other scenes share. A scene fills
// the cells, one pixel each (colour, and the character's place in the ramp / 255 in alpha, row 0 at
// the top); the screen pass looks up each pixel's cell and its character in an atlas drawn from the
// glyphs' outlines at the screen's exact cell size. A blank cell costs one texture read, not two.

export interface Glyphs {
  /** Font units per em, the ascender and descender, and the advance every glyph shares. */
  em: number;
  ascender: number;
  descender: number;
  advance: number;
  /** Each character's outline as SVG path data in font units, y up. */
  paths: Record<string, string>;
}

export interface AsciiPageOptions {
  /** The canvas, covering the page. */
  canvas: HTMLCanvasElement;
  glyphs: Glyphs;
  /** Characters from darkest to brightest. */
  ramp: string;
  /** A cell in CSS pixels, rounded to whole device pixels, and the font size in CSS pixels. */
  cell: [number, number];
  fontSize: number;
  /** The page's colour, and the field's characters from faint to brighter. */
  page: string;
  field: [string, string];
  /** The field uses the ramp's first `fieldLevels` characters. */
  fieldLevels?: number;
  /** Cells per wave of the field's noise. */
  fieldScale?: number;
}

/** A full-screen triangle's vertex shader; `corner` is attribute 0 in every program. */
export const QUAD = `#version 300 es
in vec2 corner;
void main() { gl_Position = vec4(corner, 0.0, 1.0); }`;

// The field, a faint noise over the whole page: still, so drawn once a size.
const FIELD = `#version 300 es
precision highp float;
uniform float fieldLevels, fieldScale;
uniform vec3 dim, bright;
out vec4 color;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
  vec2 i = floor(p), f = p - i, s = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), s.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), s.x), s.y);
}
float fbm(vec2 p) { return 0.5 * noise(p) + 0.3 * noise(2.0 * p + 7.0) + 0.2 * noise(4.0 * p + 1.0); }
void main() {
  float n = fbm(floor(gl_FragCoord.xy) / fieldScale);
  color = vec4(mix(dim, bright, n), min(floor(n * 0.9 * fieldLevels), fieldLevels - 1.0) / 255.0);
}`;

const SCREEN = `#version 300 es
precision highp float;
uniform highp sampler2D cells, atlas;
uniform ivec2 cellPixels;
uniform int height;
uniform vec3 page;
out vec4 color;
void main() {
  ivec2 p = ivec2(gl_FragCoord.xy);
  p.y = height - 1 - p.y;
  ivec2 index = p / cellPixels;
  vec4 c = texelFetch(cells, index, 0);
  int glyph = int(c.a * 255.0 + 0.5);
  color = vec4(page, 1.0);
  if (glyph > 0) {
    ivec2 inside = p - index * cellPixels;
    color.rgb = mix(page, c.rgb, texelFetch(atlas, ivec2(glyph * cellPixels.x + inside.x, inside.y), 0).r);
  }
}`;

export class AsciiPage {
  readonly gl: WebGL2RenderingContext;
  /** The grid, and how a CSS pixel maps onto it; current after resize(). */
  cols = 1;
  rows = 1;
  ratio = 1;
  cellPixels: [number, number] = [1, 1];
  private cells?: Target;
  private fieldTarget?: Target;
  private atlas?: WebGLTexture;
  private atlasKey = '';
  private quad: WebGLVertexArrayObject;
  private fieldProgram: Program;
  private screen: Program;

  constructor(private o: AsciiPageOptions) {
    const gl = o.canvas.getContext('webgl2', { alpha: false, antialias: false, depth: false, stencil: false, premultipliedAlpha: false, powerPreference: 'high-performance' });
    if (!gl) throw new Error('AsciiPage needs WebGL2');
    this.gl = gl;
    this.quad = gl.createVertexArray()!;
    gl.bindVertexArray(this.quad);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    gl.bindVertexArray(null);
    this.fieldProgram = program(gl, QUAD, FIELD);
    this.screen = program(gl, QUAD, SCREEN);
  }

  /** The still field's cells, for a scene to show where it is dark. */
  get field() { return this.fieldTarget!.texture; }

  /** Fits the canvas to its place on the page. */
  resize() {
    const { gl, o } = this;
    this.ratio = Math.min(devicePixelRatio || 1, 3);
    const w = Math.max(1, Math.round(o.canvas.clientWidth * this.ratio)), h = Math.max(1, Math.round(o.canvas.clientHeight * this.ratio));
    if (o.canvas.width !== w) o.canvas.width = w;
    if (o.canvas.height !== h) o.canvas.height = h;
    this.cellPixels = [Math.max(1, Math.round(o.cell[0] * this.ratio)), Math.max(1, Math.round(o.cell[1] * this.ratio))];
    this.cols = Math.ceil(w / this.cellPixels[0]);
    this.rows = Math.ceil(h / this.cellPixels[1]);
    this.cells = target(gl, this.cols, this.rows, false, this.cells);
    this.fieldTarget = target(gl, this.cols, this.rows, false, this.fieldTarget);
    const key = `${this.cellPixels} ${this.ratio}`;
    if (key !== this.atlasKey) {
      if (this.atlas) gl.deleteTexture(this.atlas);
      this.atlas = drawAtlas(gl, o, this.cellPixels, this.ratio);
      this.atlasKey = key;
    }

    const field = this.fieldProgram, screen = this.screen;
    gl.useProgram(field.use());
    gl.uniform1f(field.at('fieldLevels'), o.fieldLevels ?? 4);
    gl.uniform1f(field.at('fieldScale'), o.fieldScale ?? 10);
    gl.uniform3fv(field.at('dim'), rgb(o.field[0]));
    gl.uniform3fv(field.at('bright'), rgb(o.field[1]));
    this.pass(this.fieldTarget);

    gl.useProgram(screen.use());
    gl.uniform1i(screen.at('cells'), 0);
    gl.uniform1i(screen.at('atlas'), 1);
    gl.uniform2i(screen.at('cellPixels'), ...this.cellPixels);
    gl.uniform1i(screen.at('height'), h);
    gl.uniform3fv(screen.at('page'), rgb(o.page));
  }

  /** Runs the program in use over a whole target, or over the canvas. */
  pass(to?: { framebuffer: WebGLFramebuffer; width: number; height: number }) {
    const { gl } = this;
    gl.bindFramebuffer(gl.FRAMEBUFFER, to?.framebuffer ?? null);
    gl.viewport(0, 0, to?.width ?? this.o.canvas.width, to?.height ?? this.o.canvas.height);
    // Every pixel is overwritten: a tiled GPU need not load what was there.
    if (to) gl.invalidateFramebuffer(gl.FRAMEBUFFER, [gl.COLOR_ATTACHMENT0]);
    gl.bindVertexArray(this.quad);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.bindVertexArray(null);
  }

  /** Fills the cells with the program in use, its textures bound, and shows them. */
  draw() {
    const { gl } = this;
    this.pass(this.cells);
    gl.useProgram(this.screen.use());
    gl.activeTexture(gl.TEXTURE1);
    gl.bindTexture(gl.TEXTURE_2D, this.atlas!);
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, this.cells!.texture);
    this.pass();
  }
}

export interface Target { framebuffer: WebGLFramebuffer; texture: WebGLTexture; depth?: WebGLRenderbuffer; width: number; height: number }

/** A colour target (RGBA8, linear filtering), with depth if asked; the old one freed. */
export function target(gl: WebGL2RenderingContext, width: number, height: number, depth: boolean, old?: Target): Target {
  if (old) {
    if (old.width === width && old.height === height) return old;
    gl.deleteFramebuffer(old.framebuffer); gl.deleteTexture(old.texture); if (old.depth) gl.deleteRenderbuffer(old.depth);
  }
  const texture = gl.createTexture()!;
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, width, height);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  const framebuffer = gl.createFramebuffer()!;
  gl.bindFramebuffer(gl.FRAMEBUFFER, framebuffer);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0);
  let renderbuffer: WebGLRenderbuffer | undefined;
  if (depth) {
    renderbuffer = gl.createRenderbuffer()!;
    gl.bindRenderbuffer(gl.RENDERBUFFER, renderbuffer);
    gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT24, width, height);
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, renderbuffer);
  }
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  return { framebuffer, texture, depth: renderbuffer, width, height };
}

export interface Program {
  /** The program, checked the first time it is used, so programs compile side by side until then. */
  use(): WebGLProgram;
  at(uniform: string): WebGLUniformLocation | null;
}

/** Compiles a program; its attributes are numbered as given. */
export function program(gl: WebGL2RenderingContext, vertex: string, fragment: string, attributes = ['corner']): Program {
  const p = gl.createProgram()!;
  for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]] as const) {
    const s = gl.createShader(type)!;
    gl.shaderSource(s, source);
    gl.compileShader(s);
    gl.attachShader(p, s);
  }
  attributes.forEach((name, i) => gl.bindAttribLocation(p, i, name));
  gl.linkProgram(p);
  let checked = false;
  const locations = new Map<string, WebGLUniformLocation | null>();
  return {
    use() {
      if (!checked && !gl.getProgramParameter(p, gl.LINK_STATUS))
        throw new Error(`AsciiPage: ${gl.getProgramInfoLog(p)} ${gl.getAttachedShaders(p)!.map((s) => gl.getShaderInfoLog(s)).join(' ')}`);
      checked = true;
      return p;
    },
    at(uniform) {
      let l = locations.get(uniform);
      if (l === undefined) locations.set(uniform, (l = gl.getUniformLocation(p, uniform)));
      return l;
    },
  };
}

/** A hex colour as shaders take it. */
export const rgb = (hex: string) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255);

/** Every character of the ramp in a row, a cell each, filled from its outline at the cell's size. */
function drawAtlas(gl: WebGL2RenderingContext, o: AsciiPageOptions, [w, h]: [number, number], ratio: number) {
  const { glyphs, ramp, fontSize } = o;
  const canvas = new OffscreenCanvas(w * ramp.length, h);
  const g = canvas.getContext('2d')!;
  const scale = (fontSize * ratio) / glyphs.em;
  // The em box centred in the cell's height, the glyph in its width.
  const baseline = (h - (glyphs.ascender - glyphs.descender) * scale) / 2 + glyphs.ascender * scale;
  const left = (w - glyphs.advance * scale) / 2;
  // White on black: the red channel is each pixel's coverage.
  g.fillStyle = '#000';
  g.fillRect(0, 0, canvas.width, canvas.height);
  g.fillStyle = '#fff';
  [...ramp].forEach((ch, i) => {
    const d = glyphs.paths[ch];
    if (!d) return;
    g.setTransform(scale, 0, 0, -scale, i * w + left, baseline);
    g.fill(new Path2D(d));
  });
  const texture = gl.createTexture()!;
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, gl.RED, gl.UNSIGNED_BYTE, canvas.transferToImageBitmap());
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
  return texture;
}
