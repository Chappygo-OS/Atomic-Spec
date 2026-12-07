import { describe, expect, it } from 'vitest';
import { MAX_RANK, rankBatch } from '../src/lib/reveal';

describe('rankBatch', () => {
  it('ranks unindexed elements by batch position', () => {
    expect(rankBatch([null, null, null])).toEqual([0, 1, 2]);
  });

  it('rebases authored indices so a lone row starts at zero', () => {
    expect(rankBatch([3, 4, 5])).toEqual([0, 1, 2]);
  });

  it('puts headings first, then authored order', () => {
    expect(rankBatch([null, null, 0, 1, 2])).toEqual([0, 1, 2, 3, 4]);
  });

  it('keeps scrambled authored order relative', () => {
    expect(rankBatch([0, 5, 2, 7])).toEqual([0, 5, 2, 7]);
  });

  it('caps ranks at MAX_RANK', () => {
    expect(Math.max(...rankBatch([0, 20, 40]))).toBe(MAX_RANK);
  });
});
