import { describe, expect, it } from 'vitest';
import { buildLensPixels, rimStrips, roundedRectEdge } from '../src/lib/glass/lensMap';

const shape = { width: 200, height: 100, radius: 20, bezel: 10 };

function px(pixels: Uint8ClampedArray, w: number, x: number, y: number): [number, number] {
  const i = (y * w + x) * 4;
  return [pixels[i], pixels[i + 1]];
}

describe('roundedRectEdge', () => {
  it('reports inward distance and outward normal on a straight edge', () => {
    const e = roundedRectEdge(0, -49.5, 100, 50, 20);
    expect(e.inside).toBeCloseTo(0.5);
    expect(e.nx).toBe(0);
    expect(e.ny).toBe(-1);
  });

  it('uses a diagonal normal in the corner arc', () => {
    const e = roundedRectEdge(95, 45, 100, 50, 20);
    expect(e.nx).toBeGreaterThan(0);
    expect(e.ny).toBeGreaterThan(0);
  });
});

describe('buildLensPixels', () => {
  it('leaves the centre undisplaced', () => {
    const { pixels, w } = buildLensPixels(shape);
    expect(px(pixels, w, 100, 50)).toEqual([128, 128]);
  });

  it('displaces outward at the rim, strongest at the edge', () => {
    const { pixels, w } = buildLensPixels(shape);
    const [, edgeY] = px(pixels, w, 100, 0);
    const [, innerY] = px(pixels, w, 100, 6);
    expect(edgeY).toBeLessThan(128); // top edge: normal points up (negative y)
    expect(innerY).toBeLessThanOrEqual(128);
    expect(128 - edgeY).toBeGreaterThan(128 - innerY);
    const [rightX] = px(pixels, w, 199, 50);
    expect(rightX).toBeGreaterThan(128);
  });

  it('builds a region identical to the same area of the full map', () => {
    const full = buildLensPixels(shape);
    const strips = rimStrips(shape);
    const right = buildLensPixels(shape, strips.right);
    for (let y = 0; y < right.h; y += 7) {
      for (let x = 0; x < right.w; x += 3) {
        expect(px(right.pixels, right.w, x, y)).toEqual(
          px(full.pixels, full.w, strips.right.x + x, strips.right.y + y),
        );
      }
    }
  });
});

describe('rimStrips', () => {
  it('covers the corners with top/bottom bands and fills the sides between', () => {
    const s = rimStrips(shape);
    expect(s.top).toEqual({ x: 0, y: 0, w: 200, h: 20 });
    expect(s.bottom).toEqual({ x: 0, y: 80, w: 200, h: 20 });
    expect(s.left).toEqual({ x: 0, y: 20, w: 10, h: 60 });
    expect(s.right).toEqual({ x: 190, y: 20, w: 10, h: 60 });
  });
});
