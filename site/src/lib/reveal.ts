/**
 * Scroll reveal — each landing-page section animates into place the first
 * time it enters the viewport, once per page load. Styles and per-section
 * choreography: global.css "SCROLL REVEAL".
 *
 * State lives in the `data-reveal-state` attribute, not a class: React
 * islands own their className and would wipe a class on re-render.
 *   (absent) waiting, hidden by CSS   →   "in" transitioning   →   "done"
 * "done" has no CSS rules, so elements get their own hover/state transitions
 * back with no leftover delay.
 *
 * Gated on `html.js-reveal` (index.astro head script): without JS, with
 * reduced motion, or if this module never loads, nothing is ever hidden.
 */
import { FAST_CLASS, isIntroHidingContent, onIntroReveal } from './heroIntro';

const THRESHOLD = 0.2;
const ROOT_MARGIN = '0px 0px -10% 0px';
/** Stagger rank cap: a batch never waits longer than MAX_RANK steps. */
export const MAX_RANK = 7;
/** Longest sequence (~0.9 s) plus margin. */
const DONE_AFTER_MS = 1200;
/** Content in view before load (+ restored scroll position) appears without motion. */
const AFTER_LOAD_MS = 150;
/** Start after the hero intro's reveal fade (0.6 s), never overlapping it. */
const AFTER_INTRO_MS = 600;
const INTRO_FALLBACK_MS = 4500;

/**
 * Stagger ranks for a batch of elements entering view together. Authored
 * indices (`--i`) keep their relative order but start from zero, so a grid
 * row scrolling in alone never waits on the rows above it; elements without
 * one (headings) take their batch position first.
 */
export function rankBatch(authored: ReadonlyArray<number | null>): number[] {
  const known = authored.filter((n): n is number => n !== null);
  const base = known.length > 0 ? Math.min(...known) : 0;
  let lead = 0;
  return authored.map((i) => {
    const rank = i === null ? lead++ : lead + (i - base);
    return Math.min(Math.max(rank, 0), MAX_RANK);
  });
}

function authoredIndex(el: HTMLElement): number | null {
  const raw = el.style.getPropertyValue('--i').trim();
  const n = raw === '' ? Number.NaN : Number(raw);
  return Number.isFinite(n) ? n : null;
}

function settle(el: HTMLElement): void {
  el.dataset.revealState = 'done';
}

function reveal(batch: readonly HTMLElement[]): void {
  const ranks = rankBatch(batch.map(authoredIndex));
  batch.forEach((el, k) => {
    el.style.setProperty('--n', String(ranks[k]));
    el.dataset.revealState = 'in';
    window.setTimeout(() => settle(el), DONE_AFTER_MS);
  });
}

function observe(isInstant: () => boolean): void {
  const io = new IntersectionObserver(
    (entries) => {
      // Entries arrive in observation order, which is DOM order.
      const batch = entries.filter((e) => e.isIntersecting).map((e) => e.target as HTMLElement);
      if (batch.length === 0) return;
      batch.forEach((el) => io.unobserve(el));
      if (isInstant()) batch.forEach(settle);
      else reveal(batch);
    },
    { threshold: THRESHOLD, rootMargin: ROOT_MARGIN },
  );
  document.querySelectorAll<HTMLElement>('[data-reveal]:not([data-reveal-state])').forEach((el) => {
    // Not rendered at this breakpoint (e.g. `hidden lg:flex` connectors): it
    // can never intersect, so show it as-is in case the window is resized.
    if (el.getClientRects().length === 0) settle(el);
    else io.observe(el);
  });
}

export function initReveal(): void {
  const root = document.documentElement;
  if (!root.classList.contains('js-reveal')) return;
  (window as Window & { __rvReady?: boolean }).__rvReady = true;

  if (isIntroHidingContent(root)) {
    // After the intro everything in view animates in: it was hidden anyway.
    let started = false;
    const start = (): void => {
      if (started) return;
      started = true;
      observe(() => false);
    };
    onIntroReveal(() => {
      // Intro skipped by scrolling: the visitor is already moving down the
      // page, so start at once instead of after the hero's fade.
      const skipped = root.classList.contains(FAST_CLASS);
      window.setTimeout(start, skipped ? 0 : AFTER_INTRO_MS);
    });
    window.setTimeout(start, INTRO_FALLBACK_MS);
    return;
  }

  let instant = true;
  const endInstant = (): void => {
    window.setTimeout(() => {
      instant = false;
    }, AFTER_LOAD_MS);
  };
  if (document.readyState === 'complete') endInstant();
  else window.addEventListener('load', endInstant, { once: true });
  observe(() => instant);
}
