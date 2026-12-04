/**
 * React bindings for the liquid glass engine (src/lib/glass/engine.ts).
 *
 * The hero card refracts only along its rim: four absolutely positioned
 * strips (`<LensStrips />`) each carry their own small displacement filter,
 * so the expensive filter never runs over the middle of the card, where the
 * text is. See engine.ts for the cost model and the quality governor.
 */
import { useEffect, useRef } from 'react';
import { attachLens, startPointerLight, startQualityGovernor, type LensOptions } from '../../lib/glass/engine';

export const HERO_LENS: LensOptions = {
  id: 'hero-lens',
  bezel: 30,
  scale: -44,
  // Light frost and saturation only: the card's middle has no filter, so the
  // strips must stay close to the unfiltered backdrop or their edges show.
  blur: 1,
  saturate: 1.15,
  mode: 'strips',
};

/** Wires a glass element to the lens, the pointer light and the governor. */
export function useLiquidGlass<T extends HTMLElement>(options: LensOptions) {
  const ref = useRef<T | null>(null);
  const { id, bezel, scale, blur, saturate, mode } = options;

  useEffect(() => {
    startQualityGovernor();
    startPointerLight();
    const target = ref.current;
    if (!target) return;
    return attachLens(target, { id, bezel, scale, blur, saturate, mode });
  }, [id, bezel, scale, blur, saturate, mode]);

  return ref;
}

/** The four rim strips a `mode: 'strips'` lens draws through. Decorative. */
export function LensStrips() {
  return (
    <>
      {(['top', 'bottom', 'left', 'right'] as const).map((side) => (
        <span key={side} aria-hidden="true" className={`lens-strip lens-strip--${side}`} data-lens-strip={side} />
      ))}
    </>
  );
}
