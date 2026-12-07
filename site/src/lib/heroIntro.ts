/**
 * Hero intro — first-visit animation on the home page.
 *
 * Timeline (classes on <html>, styled in global.css "HERO INTRO"):
 *   `intro`          set before first paint by the inline head script in
 *                    index.astro: atom scaled down to fit the viewport
 *                    (--intro-scale, computed there), everything else hidden,
 *                    electrons spinning fast.
 *   `intro-settle`   after HOLD_MS: the atom grows to its normal (overflowing)
 *                    size over SETTLE_MS and the
 *                    electrons slow to their normal speed.
 *   `intro-reveal`   REVEAL_DELAY_MS later (once the grow ends, so the two
 *                    never overlap): top bar, hero card and the rest of
 *                    the page fade in; the headline starts typing.
 *   cleanup          all intro classes removed.
 *
 * Any wheel / touch / key / pointer input skips straight to the end.
 * Plays once per browser session; never under prefers-reduced-motion (both
 * decided by the head script).
 */

export const INTRO_CLASS = 'intro';
export const SETTLE_CLASS = 'intro-settle';
export const REVEAL_CLASS = 'intro-reveal';
export const FAST_CLASS = 'intro-fast';
export const INTRO_REVEAL_EVENT = 'atomicspec:intro-reveal';

export const HOLD_MS = 1000;
export const SETTLE_MS = 500;
export const REVEAL_DELAY_MS = SETTLE_MS;
export const FAST_RATE = 6;

/** Reveal fade (0.6 s in global.css) plus margin. */
const CLEANUP_MS = HOLD_MS + REVEAL_DELAY_MS + 800;
const FAST_CLEANUP_MS = 450;
const SKIP_SCROLL_Y = 40;
const SKIP_EVENTS = ['wheel', 'touchstart', 'keydown', 'pointerdown'] as const;

/** Electron playback rate during the settle: FAST_RATE eased down to 1 (cubic ease-out). */
export function settleRate(progress: number): number {
  const p = Math.min(1, Math.max(0, progress));
  const eased = 1 - (1 - p) ** 3;
  return 1 + (FAST_RATE - 1) * (1 - eased);
}

/** True while the intro is still hiding the hero content. */
export function isIntroHidingContent(root: HTMLElement = document.documentElement): boolean {
  return root.classList.contains(INTRO_CLASS) && !root.classList.contains(REVEAL_CLASS);
}

/**
 * Runs `callback` once the hero content is revealed (immediately if there is
 * no intro). Returns an unsubscribe function.
 */
export function onIntroReveal(callback: () => void): () => void {
  if (typeof document === 'undefined' || !isIntroHidingContent()) {
    callback();
    return () => {};
  }
  window.addEventListener(INTRO_REVEAL_EVENT, callback, { once: true });
  return () => window.removeEventListener(INTRO_REVEAL_EVENT, callback);
}

function electronAnimations(): Animation[] {
  return Array.from(document.querySelectorAll<HTMLElement>('.hero-ex, .hero-ey')).flatMap((el) =>
    el.getAnimations(),
  );
}

function setRate(animations: readonly Animation[], rate: number): void {
  // Changing playbackRate keeps currentTime, so the electrons don't jump.
  animations.forEach((a) => {
    a.playbackRate = rate;
  });
}

/**
 * Corrects --intro-dy (first set by the inline script after the hero in
 * index.astro) for layout shifts since then, e.g. web fonts reflowing the
 * card. The atom's rect already includes the current offset, so add the
 * remaining distance to the screen's centre.
 */
function recentreAtom(root: HTMLElement): void {
  const atom = document.querySelector<HTMLElement>('#hero .hero-atom');
  if (!atom) return;
  const rect = atom.getBoundingClientRect();
  const current = parseFloat(root.style.getPropertyValue('--intro-dy')) || 0;
  const delta = root.clientHeight / 2 - (rect.top + rect.height / 2);
  root.style.setProperty('--intro-dy', `${Math.round(current + delta)}px`);
}

/** Drives the intro. No-op unless the head script set the `intro` class. */
export function runHeroIntro(): void {
  const root = document.documentElement;
  if (!root.classList.contains(INTRO_CLASS)) return;
  // The controller loaded: it owns the timeline now, so drop the head script's failsafe.
  const failsafe = (window as Window & { __asIntroFailsafe?: number }).__asIntroFailsafe;
  if (failsafe !== undefined) clearTimeout(failsafe);

  recentreAtom(root);
  const animations = electronAnimations();
  const timers: number[] = [];
  let frame = 0;
  let finished = false;

  const later = (fn: () => void, ms: number): void => {
    timers.push(window.setTimeout(fn, ms));
  };

  const reveal = (): void => {
    if (root.classList.contains(REVEAL_CLASS)) return;
    root.classList.add(REVEAL_CLASS);
    window.dispatchEvent(new Event(INTRO_REVEAL_EVENT));
  };

  const cleanup = (): void => {
    setRate(animations, 1);
    root.classList.remove(INTRO_CLASS, SETTLE_CLASS, REVEAL_CLASS, FAST_CLASS);
  };

  const rampDown = (): void => {
    const start = performance.now();
    const step = (now: number): void => {
      const progress = (now - start) / SETTLE_MS;
      setRate(animations, settleRate(progress));
      if (progress < 1 && !finished) frame = requestAnimationFrame(step);
    };
    frame = requestAnimationFrame(step);
  };

  const skip = (): void => {
    if (finished) return;
    finished = true;
    removeSkipListeners();
    timers.forEach(clearTimeout);
    cancelAnimationFrame(frame);
    setRate(animations, 1);
    root.classList.add(FAST_CLASS, SETTLE_CLASS);
    reveal();
    window.setTimeout(cleanup, FAST_CLEANUP_MS);
  };

  function removeSkipListeners(): void {
    SKIP_EVENTS.forEach((type) => window.removeEventListener(type, skip));
  }

  // Reload restored to a scrolled position: no intro.
  if (window.scrollY > SKIP_SCROLL_Y) {
    skip();
    return;
  }

  SKIP_EVENTS.forEach((type) => window.addEventListener(type, skip, { passive: true }));
  setRate(animations, FAST_RATE);

  later(() => {
    root.classList.add(SETTLE_CLASS);
    rampDown();
  }, HOLD_MS);
  later(reveal, HOLD_MS + REVEAL_DELAY_MS);
  later(() => {
    finished = true;
    removeSkipListeners();
    cleanup();
  }, CLEANUP_MS);
}
