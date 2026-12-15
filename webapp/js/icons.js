// Line and solid icons for the web edition, drawn for this project.
// They stand in for the SF Symbols the iOS app uses. Service glyphs are
// neutral marks, not official logos (the same rule as in the app).

const STROKE = 'fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"';

function svg(body, { size = 24, className = '', viewBox = '0 0 24 24', label = '' } = {}) {
  const a11y = label ? `role="img" aria-label="${label}"` : 'aria-hidden="true" focusable="false"';
  return `<svg class="icon ${className}" width="${size}" height="${size}" viewBox="${viewBox}" ${a11y}>${body}</svg>`;
}

function gearPath() {
  const points = [];
  for (let tooth = 0; tooth < 8; tooth += 1) {
    const center = tooth * 45 - 90;
    for (const [offset, radius] of [[-17, 7.6], [-9.5, 10.2], [9.5, 10.2], [17, 7.6]]) {
      const angle = ((center + offset) * Math.PI) / 180;
      points.push(`${(12 + radius * Math.cos(angle)).toFixed(2)} ${(12 + radius * Math.sin(angle)).toFixed(2)}`);
    }
  }
  return `M${points.join('L')}Z`;
}

function starPath(cx = 12, cy = 12.4, outer = 9.6, inner = 4.15) {
  const points = [];
  for (let i = 0; i < 10; i += 1) {
    const radius = i % 2 === 0 ? outer : inner;
    const angle = ((i * 36 - 90) * Math.PI) / 180;
    points.push(`${(cx + radius * Math.cos(angle)).toFixed(2)} ${(cy + radius * Math.sin(angle)).toFixed(2)}`);
  }
  return `M${points.join('L')}Z`;
}

const GEAR = gearPath();
const STAR = starPath();
const SHIELD = 'M12 2.8l7.6 2.9v5.6c0 4.8-3.2 8.6-7.6 10-4.4-1.4-7.6-5.2-7.6-10V5.7Z';

const ICONS = {
  grid: (w) => `<g ${STROKE} stroke-width="${w}"><rect x="3.6" y="3.6" width="7" height="7" rx="2"/><rect x="13.4" y="3.6" width="7" height="7" rx="2"/><rect x="3.6" y="13.4" width="7" height="7" rx="2"/><rect x="13.4" y="13.4" width="7" height="7" rx="2"/></g>`,
  gridFill: () => '<g fill="currentColor"><rect x="3" y="3" width="8" height="8" rx="2.2"/><rect x="13" y="3" width="8" height="8" rx="2.2"/><rect x="3" y="13" width="8" height="8" rx="2.2"/><rect x="13" y="13" width="8" height="8" rx="2.2"/></g>',
  sliders: (w) => `<g ${STROKE} stroke-width="${w}"><path d="M3.5 6.5h9M17.5 6.5h3M3.5 12h3M11.5 12h9M3.5 17.5h7M15.5 17.5h5"/><circle cx="15" cy="6.5" r="2.3"/><circle cx="9" cy="12" r="2.3"/><circle cx="13" cy="17.5" r="2.3"/></g>`,
  lines: (w) => `<path ${STROKE} stroke-width="${w}" d="M4 7h16M4 12h16M4 17h16"/>`,
  gear: (w) => `<g ${STROKE} stroke-width="${w}"><path d="${GEAR}"/><circle cx="12" cy="12" r="3.1"/></g>`,
  gearFill: () => `<path fill="currentColor" fill-rule="evenodd" d="${GEAR}M12 8.6a3.4 3.4 0 1 0 0 6.8a3.4 3.4 0 1 0 0-6.8Z"/>`,
  lock: (w) => `<g ${STROKE} stroke-width="${w}"><rect x="5" y="10.6" width="14" height="10" rx="2.6"/><path d="M8.2 10.6V7.8a3.8 3.8 0 0 1 7.6 0v2.8"/></g>`,
  lockFill: () => `<rect x="4.8" y="10.2" width="14.4" height="10.8" rx="2.8" fill="currentColor"/><path ${STROKE} stroke-width="2.3" d="M8.2 10.4V7.8a3.8 3.8 0 0 1 7.6 0v2.6"/>`,
  star: (w) => `<path ${STROKE} stroke-width="${w}" d="${STAR}"/>`,
  starFill: () => `<path fill="currentColor" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round" d="${STAR}"/>`,
  starSlash: (w) => `<g ${STROKE} stroke-width="${w}"><path d="${STAR}"/><path d="M4 3.5l16 17"/></g>`,
  eye: (w) => `<g ${STROKE} stroke-width="${w}"><path d="M2.4 12s3.6-6.6 9.6-6.6 9.6 6.6 9.6 6.6-3.6 6.6-9.6 6.6S2.4 12 2.4 12Z"/><circle cx="12" cy="12" r="3"/></g>`,
  eyeSlash: (w) => `<g ${STROKE} stroke-width="${w}"><path d="M9.6 5.7A9.9 9.9 0 0 1 12 5.4c6 0 9.6 6.6 9.6 6.6a17 17 0 0 1-2.6 3.4M6.4 7.4C3.9 9.2 2.4 12 2.4 12s3.6 6.6 9.6 6.6a9.6 9.6 0 0 0 4.6-1.2"/><path d="M9.9 9.9a3 3 0 0 0 4.2 4.2"/><path d="M3.5 3.5l17 17"/></g>`,
  check: (w) => `<path ${STROKE} stroke-width="${w}" d="M5 12.6l4.4 4.4L19 7.4"/>`,
  shieldCheck: (w) => `<g ${STROKE} stroke-width="${w}"><path d="${SHIELD}"/><path d="M8.7 12.1l2.3 2.3 4.4-4.6"/></g>`,
  shieldLock: (w) => `<g ${STROKE} stroke-width="${w}"><path d="${SHIELD}"/><rect x="9" y="11" width="6" height="4.8" rx="1.2"/><path d="M10.4 11V9.7a1.6 1.6 0 0 1 3.2 0V11"/></g>`,
  shieldHalf: (w) => `<path ${STROKE} stroke-width="${w}" d="${SHIELD}"/><path fill="currentColor" d="M12 2.8v18.5c-4.4-1.4-7.6-5.2-7.6-10V5.7Z"/>`,
  parking: (w) => `<path ${STROKE} stroke-width="${Math.max(w, 2.3)}" d="M8 20V4.2h5.4a4.5 4.5 0 0 1 0 9H8"/>`,
  car: () => '<path fill="currentColor" fill-rule="evenodd" d="M5.3 10.4l1.5-3.9A2.7 2.7 0 0 1 9.3 4.8h5.4a2.7 2.7 0 0 1 2.5 1.7l1.5 3.9a2.7 2.7 0 0 1 1.9 2.6v4.3a1 1 0 0 1-1 1h-1.1v1.3a1.3 1.3 0 0 1-2.6 0v-1.3H8.1v1.3a1.3 1.3 0 0 1-2.6 0v-1.3H4.4a1 1 0 0 1-1-1V13a2.7 2.7 0 0 1 1.9-2.6ZM7.5 10.1h9l-1.1-2.9a1.2 1.2 0 0 0-1.1-.8H9.7a1.2 1.2 0 0 0-1.1.8ZM7 12.9a1.35 1.35 0 1 0 0 2.7a1.35 1.35 0 1 0 0-2.7ZM17 12.9a1.35 1.35 0 1 0 0 2.7a1.35 1.35 0 1 0 0-2.7Z"/>',
  person: () => '<g fill="currentColor"><circle cx="12" cy="7.6" r="4.1"/><path d="M4.4 20.1c0-4 3.4-6.7 7.6-6.7s7.6 2.7 7.6 6.7a1 1 0 0 1-1 1H5.4a1 1 0 0 1-1-1Z"/></g>',
  personCheck: (w) => `<g fill="currentColor"><circle cx="9.4" cy="7.8" r="3.8"/><path d="M2.4 19.9c0-3.7 3.1-6.2 7-6.2 2 0 3.8.7 5 1.8l-1.6 5.4H3.4a1 1 0 0 1-1-1Z"/></g><path ${STROKE} stroke-width="${Math.max(w, 2)}" d="M14.6 16.8l2.4 2.4 4.6-4.8"/>`,
  steering: (w) => `<g ${STROKE} stroke-width="${w}"><circle cx="12" cy="12" r="9.1"/><circle cx="12" cy="12" r="2.6"/><path d="M3.3 10.6c2.9-.4 5.3.1 6.3 1.3M20.7 10.6c-2.9-.4-5.3.1-6.3 1.3M12 14.6v6.4"/></g>`,
  info: (w) => `<g ${STROKE} stroke-width="${w}"><circle cx="12" cy="12" r="9.1"/><path d="M12 11v5.6"/></g><circle cx="12" cy="7.7" r="1.2" fill="currentColor"/>`,
  chevron: (w) => `<path ${STROKE} stroke-width="${w}" d="M9.2 5.6l6.4 6.4-6.4 6.4"/>`,
  arrowUpForward: (w) => `<path ${STROKE} stroke-width="${w}" d="M7 17L17 7M8.6 7H17v8.4"/>`,
  reset: (w) => `<path ${STROKE} stroke-width="${w}" d="M4.7 12.2a7.4 7.4 0 1 0 2.2-5.4M4.6 4.3v4.4H9"/>`,
  palette: (w) => `<path ${STROKE} stroke-width="${w}" d="M12 3.2c-4.9 0-8.8 3.8-8.8 8.5 0 4.6 3.8 8.3 8.4 8.3 1.3 0 2-.8 2-1.8 0-.5-.2-.9-.5-1.3-.3-.4-.5-.8-.5-1.3 0-1 .8-1.8 1.8-1.8h2.1c2.6 0 4.7-2.1 4.7-4.7 0-4.3-4.1-7.9-9.2-7.9Z"/><g fill="currentColor"><circle cx="7.6" cy="11.8" r="1.25"/><circle cx="9.6" cy="7.7" r="1.25"/><circle cx="14.2" cy="7.2" r="1.25"/><circle cx="17.2" cy="10.4" r="1.25"/></g>`,
  xmark: (w) => `<path ${STROKE} stroke-width="${w}" d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>`,
  phone: (w) => `<g ${STROKE} stroke-width="${w}"><rect x="6.5" y="2.8" width="11" height="18.4" rx="2.8"/><path d="M10.4 5.6h3.2"/></g>`,
  share: (w) => `<g ${STROKE} stroke-width="${w}"><path d="M8 8.6H6.6a1.8 1.8 0 0 0-1.8 1.8v8.4a1.8 1.8 0 0 0 1.8 1.8h10.8a1.8 1.8 0 0 0 1.8-1.8v-8.4a1.8 1.8 0 0 0-1.8-1.8H16"/><path d="M12 14V3.2M8.6 6.4L12 3l3.4 3.4"/></g>`,
  gauge: (w) => `<g ${STROKE} stroke-width="${w}"><path d="M4.2 17.4a8.8 8.8 0 1 1 15.6 0"/><path d="M12 13.4l4-4.4"/></g><circle cx="12" cy="13.6" r="1.6" fill="currentColor"/>`,
};

/** Icons that point "forward" and mirror in right-to-left text, as in iOS. */
const MIRRORED = new Set(['chevron', 'arrowUpForward']);

export function icon(name, { size = 24, weight = 1.8, className = '', label = '' } = {}) {
  const draw = ICONS[name];
  if (!draw) return '';
  const mirror = MIRRORED.has(name) ? ' flip-rtl' : '';
  return svg(draw(weight), { size, className: `${className}${mirror}`, label });
}

// MARK: - Service glyphs

const GLYPHS = {
  play: {
    filled: () => '<path fill="currentColor" fill-rule="evenodd" d="M6.6 5h10.8a4.1 4.1 0 0 1 4.1 4.1v5.8a4.1 4.1 0 0 1-4.1 4.1H6.6a4.1 4.1 0 0 1-4.1-4.1V9.1A4.1 4.1 0 0 1 6.6 5ZM10.1 8.8v6.4l5.3-3.2Z"/>',
    outline: (w) => `<g ${STROKE} stroke-width="${w}"><rect x="2.8" y="5.3" width="18.4" height="13.4" rx="3.8"/><path d="M10.3 9.3v5.4l4.5-2.7Z"/></g>`,
  },
  north: {
    filled: () => '<path fill="currentColor" stroke="currentColor" stroke-width="1" stroke-linejoin="round" d="M12 2.6l7.2 17.9c.2.5-.3 1-.8.7L12 17.4l-6.4 3.8c-.5.3-1-.2-.8-.7Z"/>',
    outline: (w) => `<path ${STROKE} stroke-width="${w}" d="M12 2.8l7 17.6c.2.5-.3.9-.7.6L12 17.3 5.7 21c-.4.3-.9-.1-.7-.6Z"/>`,
  },
  pin: {
    filled: () => '<path fill="currentColor" fill-rule="evenodd" d="M12 2.2a5.6 5.6 0 1 1 0 11.2a5.6 5.6 0 1 1 0-11.2ZM12 5.9a1.9 1.9 0 1 0 0 3.8a1.9 1.9 0 1 0 0-3.8Z"/><rect x="11" y="12.6" width="2" height="9.2" rx="1" fill="currentColor"/>',
    outline: (w) => `<g ${STROKE} stroke-width="${w}"><circle cx="12" cy="7.3" r="4.3"/><path d="M12 11.6v6.6"/><path d="M8.3 16.2c-2.8.5-4.7 1.4-4.7 2.6 0 1.6 3.8 2.8 8.4 2.8s8.4-1.2 8.4-2.8c0-1.2-1.9-2.1-4.7-2.6"/></g>`,
  },
  note: {
    filled: () => '<g fill="currentColor"><ellipse cx="8.4" cy="17.4" rx="4" ry="3.2" transform="rotate(-20 8.4 17.4)"/><rect x="10.9" y="3" width="2" height="14.6" rx="1"/><path d="M11.2 3.1c3.2.2 6.4 1.9 7.4 5.6-2.1-1.4-4.6-1.8-7.4-1.6Z"/></g>',
    outline: (w) => `<g ${STROKE} stroke-width="${w}"><ellipse cx="8.4" cy="17.4" rx="3.6" ry="2.8" transform="rotate(-20 8.4 17.4)"/><path d="M11.8 16.4V3.4c3 .3 5.8 1.9 6.8 5.2-2-1.2-4.2-1.6-6.8-1.5"/></g>`,
  },
};

/**
 * The symbol of a service: a drawn glyph, or short text ("N", "13").
 * variant: 'filled' (designs 1-3) or 'outline' (design 4).
 * Glyphs never mirror in right-to-left text.
 */
export function serviceGlyph(service, { size = 22, variant = 'filled', weight = 1.6, color = '', condensed = false } = {}) {
  const glyph = service.brand.glyph;
  const style = color ? ` style="color:${color}"` : '';
  if (glyph.text) {
    const classes = ['glyph-text', variant === 'outline' ? 'is-outline' : '', condensed ? 'is-condensed' : ''].join(' ');
    return `<span class="${classes}" dir="ltr" aria-hidden="true" style="font-size:${(size * 1.05).toFixed(1)}px;${color ? `color:${color}` : ''}">${glyph.text}</span>`;
  }
  const draw = GLYPHS[glyph.symbol]?.[variant] ?? GLYPHS[glyph.symbol]?.filled;
  if (!draw) return '';
  return `<span class="glyph" dir="ltr"${style} aria-hidden="true">${svg(draw(weight), { size: Math.round(size * 1.15) })}</span>`;
}
