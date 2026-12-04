/**
 * Liquid glass engine (v0.6 site). One module drives every glass surface:
 *
 *   - attachLens(): real edge refraction via `backdrop-filter: url(#…)`.
 *     Chromium only (Safari parses but ignores SVG backdrop filters, WebKit
 *     bug 245510; Firefox doesn't support them). Can lens the whole element
 *     or only its four rim strips, so the filter never runs over the middle.
 *   - startPointerLight(): one document-level listener moves the specular
 *     highlight and rim light (--mx, --my, --la) on the glass under the cursor.
 *   - Quality governor: samples frame pacing a few times a minute. If frames
 *     are being dropped it switches the site to "lite" glass (no refraction,
 *     no pointer light, decorative motion paused) for the rest of the session.
 *
 * Cost model: a backdrop filter re-runs whenever what is behind it changes.
 * Cards sit on a static page, so they get no backdrop filter at all (tint +
 * rim light only, which is just as convincing on a dark, still background).
 * Refraction is reserved for the hero rim and the floating top bar.
 */
import { buildLensPixels, rimStrips, type LensShape, type Rect } from './lensMap';

export type GlassQuality = 'full' | 'lite';

export interface LensOptions {
  /** Unique prefix for the SVG filter ids. */
  id: string;
  /** Width of the refracting rim in CSS px. */
  bezel: number;
  /** feDisplacementMap scale in CSS px. Negative samples from inside the element. */
  scale: number;
  /** Blur applied before displacement (frost), in CSS px. */
  blur: number;
  /** Saturation boost after displacement. */
  saturate?: number;
  /**
   * 'strips': lens only the rim, through child elements marked
   * `data-lens-strip="top|bottom|left|right"`. 'whole': lens the element itself.
   */
  mode: 'whole' | 'strips';
}

const STORAGE_KEY = 'atomic-spec:glass-quality';
const SVG_NS = 'http://www.w3.org/2000/svg';
const STRIP_SIDES = ['top', 'bottom', 'left', 'right'] as const;

function matches(query: string): boolean {
  return typeof window !== 'undefined' && window.matchMedia(query).matches;
}

/* ------------------------------------------------------------------ */
/* Quality governor                                                    */
/* ------------------------------------------------------------------ */

type QualityListener = (q: GlassQuality) => void;
const listeners = new Set<QualityListener>();
let governorStarted = false;

export function getQuality(): GlassQuality {
  if (typeof document === 'undefined') return 'full';
  return document.documentElement.dataset.glass === 'lite' ? 'lite' : 'full';
}

function setQuality(q: GlassQuality): void {
  if (getQuality() === q) return;
  document.documentElement.dataset.glass = q;
  try {
    sessionStorage.setItem(STORAGE_KEY, q);
  } catch {
    /* storage blocked (private mode): the downgrade still applies to this page */
  }
  listeners.forEach((fn) => fn(q));
}

export function onQualityChange(fn: QualityListener): () => void {
  listeners.add(fn);
  return () => listeners.delete(fn);
}

/** Length of one sampling window. Time-based: a stalled page must still get a verdict. */
const SAMPLE_MS = 1200;
/** A frame counts as dropped when it takes this many times the refresh interval. */
const DROP_FACTOR = 1.6;
/** Share of dropped frames in one window that counts as a strike. */
const STRIKE_RATIO = 0.18;
/** Share of dropped frames that downgrades immediately. */
const SEVERE_RATIO = 0.35;
/** Median frame time (ms) above which the page is too slow, whatever the refresh rate. */
const SLOW_MEDIAN_MS = 24;
/** Median frame time (ms) that means rAF is throttled, not that the page is slow. */
const THROTTLED_MEDIAN_MS = 250;
const FIRST_SAMPLE_MS = 400;
const SAMPLE_EVERY_MS = 8000;

export interface FrameVerdict {
  /** Share of frames that missed at least one refresh. */
  dropRatio: number;
  /** Median frame time in ms. */
  median: number;
}

/**
 * Judges a list of frame intervals (ms). The display's refresh interval is
 * estimated as the 10th-percentile frame, so 60/120/144 Hz screens and 30fps
 * battery-saver caps are judged fairly: only *dropped* frames count.
 */
export function judgeFrames(times: readonly number[]): FrameVerdict {
  if (times.length === 0) return { dropRatio: 1, median: Infinity };
  const sorted = [...times].sort((a, b) => a - b);
  const refresh = Math.max(sorted[Math.floor(sorted.length * 0.1)], 4);
  const dropped = times.filter((t) => t > refresh * DROP_FACTOR).length;
  return { dropRatio: dropped / times.length, median: sorted[sorted.length >> 1] };
}

/** True when the verdict alone should switch to lite glass. */
export function isSevere(v: FrameVerdict): boolean {
  return v.median > SLOW_MEDIAN_MS || v.dropRatio >= SEVERE_RATIO;
}

/** Samples frames for SAMPLE_MS of wall time (not a frame count). */
function sampleWindow(onDone: (v: FrameVerdict) => void): void {
  const times: number[] = [];
  const start = performance.now();
  let last = start;
  const tick = (now: number): void => {
    times.push(now - last);
    last = now;
    if (document.visibilityState !== 'visible') return; // hidden: discard
    if (now - start < SAMPLE_MS) {
      requestAnimationFrame(tick);
      return;
    }
    const verdict = judgeFrames(times);
    // ~1 s frames = the browser is throttling rAF (window occluded or
    // backgrounded while still reported visible), not a slow page: discard.
    if (verdict.median > THROTTLED_MEDIAN_MS) return;
    onDone(verdict);
  };
  requestAnimationFrame(tick);
}

/**
 * Software rendering (GPU acceleration off, blocklisted GPU, remote desktop):
 * every filter runs on the CPU, so refraction can never be afforded.
 */
function isSoftwareRendered(): boolean {
  try {
    const gl = document.createElement('canvas').getContext('webgl', { failIfMajorPerformanceCaveat: true });
    if (!gl) return true;
    const info = gl.getExtension('WEBGL_debug_renderer_info');
    const renderer = info ? String(gl.getParameter(info.UNMASKED_RENDERER_WEBGL)) : '';
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /swiftshader|llvmpipe|software|basic render/i.test(renderer);
  } catch {
    return true;
  }
}

/** Starts the governor once per page. Safe to call from every component. */
export function startQualityGovernor(): void {
  if (governorStarted || typeof window === 'undefined') return;
  governorStarted = true;

  let stored: string | null = null;
  try {
    stored = sessionStorage.getItem(STORAGE_KEY);
  } catch {
    stored = null;
  }
  if (stored === 'lite' || isSoftwareRendered()) {
    setQuality('lite');
    return;
  }
  document.documentElement.dataset.glass = 'full';

  let strikes = 0;
  const run = (): void => {
    if (getQuality() === 'lite') return;
    if (document.visibilityState !== 'visible') {
      setTimeout(run, SAMPLE_EVERY_MS);
      return;
    }
    sampleWindow((v) => {
      if (isSevere(v)) strikes += 2;
      else if (v.dropRatio >= STRIKE_RATIO) strikes += 1;
      else strikes = Math.max(0, strikes - 1);
      if (strikes >= 2) {
        setQuality('lite');
        return;
      }
      setTimeout(run, SAMPLE_EVERY_MS);
    });
  };
  setTimeout(run, FIRST_SAMPLE_MS);
  // Scrolling is when the lens costs most: re-check soon after a scroll starts.
  let scrollCheck: ReturnType<typeof setTimeout> | undefined;
  window.addEventListener(
    'scroll',
    () => {
      if (scrollCheck || getQuality() === 'lite') return;
      scrollCheck = setTimeout(() => {
        sampleWindow((v) => {
          if (isSevere(v) || v.dropRatio >= STRIKE_RATIO * 1.5) setQuality('lite');
          scrollCheck = undefined;
        });
      }, 50);
    },
    { passive: true },
  );
}

/* ------------------------------------------------------------------ */
/* Lens                                                                */
/* ------------------------------------------------------------------ */

/** Chromium is the only engine that renders SVG filters in `backdrop-filter`. */
export function supportsBackdropSvgFilter(): boolean {
  if (typeof navigator === 'undefined') return false;
  const brands = (navigator as Navigator & { userAgentData?: { brands?: { brand: string }[] } })
    .userAgentData?.brands;
  if (brands?.some((b) => b.brand === 'Chromium')) return true;
  // iOS Chrome/Edge use WebKit and identify as CriOS/EdgiOS, not "Chrome/".
  return /\bChrome\/\d+/.test(navigator.userAgent) && !/\b(CriOS|EdgiOS)\b/.test(navigator.userAgent);
}

export function lensAllowed(): boolean {
  return (
    supportsBackdropSvgFilter() &&
    getQuality() === 'full' &&
    !matches('(prefers-reduced-transparency: reduce)') &&
    !matches('(prefers-contrast: more)')
  );
}

let filterHost: SVGSVGElement | null = null;

function host(): SVGSVGElement {
  if (filterHost?.isConnected) return filterHost;
  const svg = document.createElementNS(SVG_NS, 'svg');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  svg.setAttribute('width', '0');
  svg.setAttribute('height', '0');
  svg.style.position = 'absolute';
  svg.style.pointerEvents = 'none';
  document.body.appendChild(svg);
  filterHost = svg;
  return svg;
}

function mapToDataUrl(shape: LensShape, region: Rect): { href: string; w: number; h: number } | null {
  const { pixels, w, h } = buildLensPixels(shape, region);
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');
  if (!ctx) return null;
  ctx.putImageData(new ImageData(pixels, w, h), 0, 0);
  return { href: canvas.toDataURL('image/png'), w, h };
}

function el<K extends string>(name: K, attrs: Record<string, string | number>): SVGElement {
  const node = document.createElementNS(SVG_NS, name);
  Object.entries(attrs).forEach(([k, v]) => node.setAttribute(k, String(v)));
  return node;
}

/** Creates or replaces one filter: feImage(map) → blur → displace → saturate. */
function upsertFilter(id: string, map: { href: string; w: number; h: number }, opts: LensOptions): void {
  const svg = host();
  svg.querySelector(`#${CSS.escape(id)}`)?.remove();
  const filter = el('filter', {
    id,
    x: 0,
    y: 0,
    width: map.w,
    height: map.h,
    filterUnits: 'userSpaceOnUse',
    primitiveUnits: 'userSpaceOnUse',
    'color-interpolation-filters': 'sRGB',
  });
  filter.append(
    el('feImage', { href: map.href, x: 0, y: 0, width: map.w, height: map.h, preserveAspectRatio: 'none', result: 'map' }),
    el('feGaussianBlur', { in: 'SourceGraphic', stdDeviation: opts.blur, result: 'soft' }),
    el('feDisplacementMap', { in: 'soft', in2: 'map', scale: opts.scale, xChannelSelector: 'R', yChannelSelector: 'G', result: 'bent' }),
    el('feColorMatrix', { in: 'bent', type: 'saturate', values: opts.saturate ?? 1.5 }),
  );
  svg.appendChild(filter);
}

function removeFilters(prefix: string): void {
  filterHost?.querySelectorAll(`[id^="${CSS.escape(prefix)}"]`).forEach((n) => n.remove());
}

/**
 * Refracts the element's rim. Rebuilds on resize, turns itself off if the
 * governor downgrades to lite. Returns a cleanup function.
 */
export function attachLens(target: HTMLElement, opts: LensOptions): () => void {
  if (!lensAllowed()) return () => undefined;

  const strips = opts.mode === 'strips'
    ? STRIP_SIDES.map((side) => ({ side, node: target.querySelector<HTMLElement>(`[data-lens-strip="${side}"]`) }))
    : [];
  let timer: ReturnType<typeof setTimeout> | undefined;

  const clear = (): void => {
    target.classList.remove('is-lensed');
    target.style.removeProperty('backdrop-filter');
    strips.forEach(({ node }) => node?.style.removeProperty('backdrop-filter'));
    removeFilters(opts.id);
  };

  const build = (): void => {
    if (!lensAllowed()) {
      clear();
      return;
    }
    const rect = target.getBoundingClientRect();
    if (rect.width < 2 || rect.height < 2) return;
    const shape: LensShape = {
      width: rect.width,
      height: rect.height,
      radius: parseFloat(getComputedStyle(target).borderTopLeftRadius) || 16,
      bezel: opts.bezel,
    };

    if (opts.mode === 'whole') {
      const map = mapToDataUrl(shape, { x: 0, y: 0, w: shape.width, h: shape.height });
      if (!map) return;
      upsertFilter(opts.id, map, opts);
      target.style.setProperty('backdrop-filter', `url(#${opts.id})`);
    } else {
      const regions = rimStrips(shape);
      strips.forEach(({ side, node }) => {
        if (!node) return;
        const r = regions[side];
        // Strips are positioned inside the border box; clientLeft/Top = border width.
        Object.assign(node.style, {
          left: `${r.x - target.clientLeft}px`,
          top: `${r.y - target.clientTop}px`,
          width: `${r.w}px`,
          height: `${r.h}px`,
        });
        const map = mapToDataUrl(shape, r);
        if (!map) return;
        const id = `${opts.id}-${side}`;
        upsertFilter(id, map, opts);
        node.style.setProperty('backdrop-filter', `url(#${id})`);
      });
    }
    target.classList.add('is-lensed');
  };

  const ro = new ResizeObserver(() => {
    clearTimeout(timer);
    timer = setTimeout(build, 120);
  });
  ro.observe(target);
  build();
  const offQuality = onQualityChange((q) => {
    if (q === 'lite') clear();
  });

  return () => {
    clearTimeout(timer);
    ro.disconnect();
    offQuality();
    clear();
  };
}

/* ------------------------------------------------------------------ */
/* Pointer light                                                       */
/* ------------------------------------------------------------------ */

let lightStarted = false;

/**
 * One passive listener for the whole page. The lit element is the nearest
 * `[data-glass-light]` under the pointer, or the `[data-glass-light]` inside
 * the nearest `[data-glass-light-scope]` (the hero lights its card from
 * anywhere in the section).
 */
export function startPointerLight(): void {
  if (lightStarted || typeof window === 'undefined') return;
  if (!matches('(pointer: fine)') || matches('(prefers-reduced-motion: reduce)')) return;
  lightStarted = true;

  let lit: HTMLElement | null = null;
  let raf = 0;
  let lastEvent: PointerEvent | null = null;

  const release = (): void => {
    lit?.classList.remove('is-lit');
    lit = null;
  };

  const frame = (): void => {
    raf = 0;
    const e = lastEvent;
    if (!e || getQuality() === 'lite') {
      release();
      return;
    }
    const start = e.target instanceof Element ? e.target : null;
    const next =
      start?.closest<HTMLElement>('[data-glass-light]') ??
      start?.closest('[data-glass-light-scope]')?.querySelector<HTMLElement>('[data-glass-light]') ??
      null;
    if (next !== lit) release();
    if (!next) return;
    lit = next;
    const rect = next.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;
    const angle = (Math.atan2(x - rect.width / 2, -(y - rect.height / 2)) * 180) / Math.PI;
    next.style.setProperty('--mx', `${x.toFixed(1)}px`);
    next.style.setProperty('--my', `${y.toFixed(1)}px`);
    next.style.setProperty('--la', `${angle.toFixed(1)}deg`);
    next.classList.add('is-lit');
  };

  document.addEventListener(
    'pointermove',
    (e) => {
      lastEvent = e;
      if (!raf) raf = requestAnimationFrame(frame);
    },
    { passive: true },
  );
  document.documentElement.addEventListener('pointerleave', release);
}
