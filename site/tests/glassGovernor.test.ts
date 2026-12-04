import { describe, expect, it } from 'vitest';
import { isSevere, judgeFrames } from '../src/lib/glass/engine';

const repeat = (ms: number, n: number): number[] => Array.from({ length: n }, () => ms);

describe('judgeFrames', () => {
  it('treats a steady 60fps as healthy', () => {
    const v = judgeFrames(repeat(16.7, 72));
    expect(v.dropRatio).toBe(0);
    expect(isSevere(v)).toBe(false);
  });

  it('treats a steady 30fps battery-saver cap as healthy-paced but slow', () => {
    const v = judgeFrames(repeat(33.3, 36));
    expect(v.dropRatio).toBe(0);
    expect(isSevere(v)).toBe(true); // median above budget: lens not affordable
  });

  it('flags a 144Hz screen that keeps missing vsyncs', () => {
    const v = judgeFrames([...repeat(6.9, 60), ...repeat(20.8, 40)]);
    expect(v.dropRatio).toBeCloseTo(0.4);
    expect(isSevere(v)).toBe(true);
  });

  it('flags a near-stalled page from just a few frames', () => {
    expect(isSevere(judgeFrames([400, 380, 420]))).toBe(true);
  });

  it('treats an empty sample as severe', () => {
    expect(isSevere(judgeFrames([]))).toBe(true);
  });
});
