/**
 * Displacement maps for the liquid-glass lens (pure, DOM-free, unit-tested).
 *
 * A map encodes, per pixel, how far the backdrop is shifted: R = x, G = y,
 * 128 = no shift. Only a rim ("bezel") of `bezel` px along the rounded edge
 * is displaced; vectors point outward and grow towards the edge (convex
 * profile), so content bends as it crosses the rim, like Apple's Liquid Glass.
 *
 * `region` lets a caller build the map for just one part of the element
 * (e.g. a thin strip along the top edge). The hero uses four strips so the
 * expensive filter only runs over the rim, not the whole card.
 */

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface LensShape {
  /** Full element width/height in CSS px. */
  width: number;
  height: number;
  /** Corner radius in CSS px. */
  radius: number;
  /** Width of the refracting rim in CSS px. */
  bezel: number;
}

const NEUTRAL = 128;

/**
 * Inward distance from the edge of a rounded rectangle centred on the origin
 * (>= 0 inside) and the outward unit normal of the nearest edge.
 */
export function roundedRectEdge(
  px: number,
  py: number,
  halfW: number,
  halfH: number,
  radius: number,
): { inside: number; nx: number; ny: number } {
  const r = Math.min(radius, halfW, halfH);
  const ax = Math.abs(px) - (halfW - r);
  const ay = Math.abs(py) - (halfH - r);
  const sx = Math.sign(px) || 1;
  const sy = Math.sign(py) || 1;

  if (ax > 0 && ay > 0) {
    const len = Math.hypot(ax, ay) || 1;
    return { inside: r - len, nx: (ax / len) * sx, ny: (ay / len) * sy };
  }
  if (ax > ay) return { inside: r - ax, nx: sx, ny: 0 };
  return { inside: r - ay, nx: 0, ny: sy };
}

/** Builds RGBA pixels for `region` (defaults to the whole element). */
export function buildLensPixels(shape: LensShape, region?: Rect): { pixels: Uint8ClampedArray<ArrayBuffer>; w: number; h: number } {
  const full: Rect = { x: 0, y: 0, w: shape.width, h: shape.height };
  const r = region ?? full;
  const w = Math.max(1, Math.round(r.w));
  const h = Math.max(1, Math.round(r.h));
  const halfW = shape.width / 2;
  const halfH = shape.height / 2;
  const pixels = new Uint8ClampedArray(w * h * 4);

  for (let y = 0; y < h; y += 1) {
    for (let x = 0; x < w; x += 1) {
      const i = (y * w + x) * 4;
      const { inside, nx, ny } = roundedRectEdge(
        r.x + x + 0.5 - halfW,
        r.y + y + 0.5 - halfH,
        halfW,
        halfH,
        shape.radius,
      );
      let dx = 0;
      let dy = 0;
      if (inside >= 0 && inside < shape.bezel) {
        const t = 1 - inside / shape.bezel;
        const strength = t * t * t;
        dx = nx * strength;
        dy = ny * strength;
      }
      pixels[i] = Math.round(NEUTRAL + dx * 127);
      pixels[i + 1] = Math.round(NEUTRAL + dy * 127);
      pixels[i + 2] = NEUTRAL;
      pixels[i + 3] = 255;
    }
  }
  return { pixels, w, h };
}

/**
 * The four rim strips of an element: top and bottom span the full width and
 * are as tall as the larger of bezel and radius (so they cover the corners);
 * left and right fill the gap between them.
 */
export function rimStrips(shape: LensShape): { top: Rect; bottom: Rect; left: Rect; right: Rect } {
  const band = Math.ceil(Math.max(shape.bezel, Math.min(shape.radius, shape.height / 2)));
  const side = Math.ceil(shape.bezel);
  const midH = Math.max(0, shape.height - 2 * band);
  return {
    top: { x: 0, y: 0, w: shape.width, h: band },
    bottom: { x: 0, y: shape.height - band, w: shape.width, h: band },
    left: { x: 0, y: band, w: side, h: midH },
    right: { x: shape.width - side, y: band, w: side, h: midH },
  };
}
