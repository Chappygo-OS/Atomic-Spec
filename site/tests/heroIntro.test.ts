import { describe, expect, it } from 'vitest';
import { FAST_RATE, settleRate } from '../src/lib/heroIntro';

describe('settleRate', () => {
  it('starts at the fast rate and ends at normal speed', () => {
    expect(settleRate(0)).toBe(FAST_RATE);
    expect(settleRate(1)).toBe(1);
  });

  it('clamps progress outside 0..1', () => {
    expect(settleRate(-1)).toBe(FAST_RATE);
    expect(settleRate(2)).toBe(1);
  });

  it('decreases monotonically', () => {
    const samples = [0, 0.1, 0.25, 0.5, 0.75, 0.9, 1].map(settleRate);
    samples.slice(1).forEach((rate, i) => expect(rate).toBeLessThanOrEqual(samples[i]));
  });
});
