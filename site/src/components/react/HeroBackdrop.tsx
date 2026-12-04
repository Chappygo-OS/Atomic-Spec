/**
 * HeroBackdrop — the "Orbital Lens" background behind the hero glass (v0.6 site).
 *
 * Why it exists: glass only reads as glass when there is colour and structure
 * behind it to bend. The previous hero sat on an almost flat surface, so the
 * card looked like a grey box. This layer gives the lens something to refract:
 *
 *   1. Three soft colour fields (iris / cyan / emerald) drifting slowly.
 *      Plain radial gradients, no `filter: blur()` — cheap to composite.
 *   2. An atom: three elliptical orbits at 0° / 60° / 120°, each carrying an
 *      "electron" that travels its path (CSS transforms, compositor-only).
 *      The whole atom precesses very slowly, in 20 Hz steps.
 *      The orbits are wider than the card, so they cross its rim and visibly
 *      kink where the glass lenses them.
 *
 * Motion policy:
 *   - Transform-only CSS animations. Slow drift/precession advance in small
 *     steps (10-20 Hz), so most frames change nothing behind the glass rim.
 *   - Paused while the hero is off-screen or the tab is hidden.
 *   - `prefers-reduced-motion`: everything static (no electrons travelling,
 *     no drift); the composition still reads as an atom.
 *   - Decorative only: `aria-hidden`, `pointer-events: none`.
 */
import { useEffect, useRef } from 'react';

interface Orbit {
  rotate: number;
  color: string;
  duration: number;
  opacity: number;
}

const ORBITS: readonly Orbit[] = [
  { rotate: 0, color: 'var(--color-primary)', duration: 13, opacity: 0.7 },
  { rotate: 60, color: 'var(--color-secondary)', duration: 17, opacity: 0.6 },
  { rotate: 120, color: 'var(--color-gate-open)', duration: 21, opacity: 0.55 },
];

const CX = 800;
const CY = 500;
const RX = 700;
const RY = 215;

/** Closed elliptical orbit path. The CSS electrons (global.css) use the same RX/RY ratios. */
const ORBIT_PATH = `M ${CX - RX} ${CY} a ${RX} ${RY} 0 1 0 ${2 * RX} 0 a ${RX} ${RY} 0 1 0 ${-2 * RX} 0`;

/** Pauses the CSS animation when the hero is off-screen or the tab is hidden. */
function usePauseWhenHidden(ref: React.RefObject<HTMLDivElement | null>): void {
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    let onScreen = true;

    const apply = (): void => {
      const run = onScreen && document.visibilityState === 'visible';
      el.dataset.paused = run ? 'false' : 'true';
    };

    const io = new IntersectionObserver(([entry]) => {
      onScreen = entry.isIntersecting;
      apply();
    });
    io.observe(el);
    document.addEventListener('visibilitychange', apply);
    return () => {
      io.disconnect();
      document.removeEventListener('visibilitychange', apply);
    };
  }, [ref]);
}

export default function HeroBackdrop({ reduced }: { reduced: boolean }) {
  const ref = useRef<HTMLDivElement | null>(null);
  usePauseWhenHidden(ref);

  return (
    <div ref={ref} aria-hidden="true" className={`hero-backdrop${reduced ? ' is-reduced' : ''}`} data-paused="false">
      <div className="hero-field hero-field--iris" />
      <div className="hero-field hero-field--cyan" />
      <div className="hero-field hero-field--emerald" />

      <div className="hero-atom">
        <svg viewBox="0 0 1600 1000" preserveAspectRatio="xMidYMid meet" focusable="false">
          <defs>
            <radialGradient id="hero-nucleus-glow">
              <stop offset="0%" stopColor="var(--color-primary-soft)" stopOpacity="0.55" />
              <stop offset="100%" stopColor="var(--color-primary)" stopOpacity="0" />
            </radialGradient>
          </defs>

          <circle cx={CX} cy={CY} r="190" fill="url(#hero-nucleus-glow)" />

          {ORBITS.map((orbit) => (
            <path
              key={orbit.rotate}
              d={ORBIT_PATH}
              transform={`rotate(${orbit.rotate} ${CX} ${CY})`}
              fill="none"
              stroke={orbit.color}
              strokeOpacity={orbit.opacity}
              strokeWidth="2"
              vectorEffect="non-scaling-stroke"
            />
          ))}
        </svg>

        {/* Electrons: small HTML dots moved by compositor-only CSS transforms
            (two sine-eased axes trace the ellipse). Unlike SMIL, this needs no
            main-thread work or SVG repaint per frame. Under reduced motion
            they rest at the start of their orbit. */}
        {ORBITS.map((orbit) => (
          <div
            key={orbit.rotate}
            className="hero-orbit"
            style={{ rotate: `${orbit.rotate}deg`, '--t': `${orbit.duration}s`, color: orbit.color } as React.CSSProperties}
          >
            <div className="hero-ex">
              <div className="hero-ey">
                <span className="hero-electron" />
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
