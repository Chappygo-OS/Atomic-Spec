/**
 * HeroBackdrop — the atom behind the hero card (v0.6 site).
 *
 * Three soft colour fields and three elliptical orbits (0° / 60° / 120°),
 * all static, plus one "electron" per orbit travelling its path.
 *
 * Performance first (the earlier animated version lagged on integrated GPUs):
 *   - The only motion is the three small electrons, moved by compositor-only
 *     CSS transforms (global.css: .hero-orbit / .hero-ex / .hero-ey).
 *   - Paused while the hero is off-screen or the tab is hidden.
 *   - Each electron starts at a random point of its orbit on every load.
 *   - `prefers-reduced-motion`: electrons rest at the start of their orbit.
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

/** Tilt of the whole atom, in degrees. Baked into the SVG/orbits, not a CSS rotate (Firefox scroll cost). */
const TILT = -8;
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
              transform={`rotate(${orbit.rotate + TILT} ${CX} ${CY})`}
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
        {ORBITS.map((orbit, i) => (
          <div
            key={orbit.rotate}
            className="hero-orbit"
            style={
              {
                rotate: `${orbit.rotate + TILT}deg`,
                '--t': `${orbit.duration}s`,
                // Random start position per load: --hero-phase-N is set before
                // first paint by BaseLayout's head script (root-level, so the
                // static SSR markup stays identical and hydration never fights it).
                '--phase': `var(--hero-phase-${i}, 0s)`,
                color: orbit.color,
              } as React.CSSProperties
            }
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
