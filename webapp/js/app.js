// NIV CAR MEDIA, web edition: the screens.
//
// Draws the four designs of the iOS app (0.2.1) and its shared screens:
// settings, the design picker, arrange, the driving-safety sheet and the
// confirmations. Every tap on a service goes through model.select(), where
// the one shared safety decision is made (core.js). The designs only draw.

import {
  HomeModel, PreferencesStore, SERVICES, THEMES, DEFAULT_THEME, WEB_VERSION, APP_VERSION,
  launchURL, serviceById,
} from './core.js';
import { icon, serviceGlyph } from './icons.js';

// MARK: - Setup

function browserStorage() {
  try {
    const probe = '__niv_probe__';
    window.localStorage.setItem(probe, '1');
    window.localStorage.removeItem(probe);
    return window.localStorage;
  } catch {
    // Storage blocked: keep working for this visit; saving reports an error.
    return {
      getItem: () => null,
      setItem: () => { throw new Error('storage unavailable'); },
      removeItem: () => {},
    };
  }
}

const model = new HomeModel(new PreferencesStore(browserStorage()));
const appRoot = document.getElementById('app');
const modalRoot = document.getElementById('modal-root');
const promptRoot = document.getElementById('prompt-root');
const dialogRoot = document.getElementById('dialog-root');
const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)');

/** Page-only state: which screen is open. Never saved. */
const ui = {
  modal: null, // 'settings' | 'arrange'
  settingsPage: 'main', // 'main' | 'theme'
  confirmReset: false,
  menu: null, // { id, x, y }
  /** The driving simulation. Memory only: every visit starts without it. */
  simulating: false,
};

const THEME_INFO = {
  noir: { number: 1, name: 'Noir', tagline: 'לילה ושמפניה. שחור עמוק ושקט' },
  grandTouring: { number: 2, name: 'Grand Touring', tagline: 'יוקרה גרמנית, זכוכית ותאורת אווירה' },
  corsa: { number: 3, name: 'Corsa', tagline: 'ספורט: חד, מהיר ואגרסיבי' },
  pure: { number: 4, name: 'Pure', tagline: 'טכנולוגי: נקי, שטוח ומינימליסטי' },
};

const STATUS = {
  unknown: { title: 'וידאו באישור חניה', code: 'READY', icon: 'shieldHalf' },
  parked: { title: 'חונה', code: 'PARK', icon: 'parking' },
  driving: { title: 'בנסיעה · וידאו נעול', code: 'DRIVE', icon: 'car' },
  passenger: { title: 'מצב נוסע · וידאו פתוח', code: 'PASSENGER', icon: 'person' },
};

const OPEN_MODE_INFO = {
  preferApp: {
    title: 'באפליקציה, אם מותקנת',
    explanation: 'הקישור מועבר ל-iOS: אם האפליקציה של השירות מותקנת, iOS יכול לפתוח אותה. אחרת נפתח האתר של השירות.',
  },
  systemBrowser: {
    title: 'באתר, בכרטיסייה חדשה',
    explanation: 'האתרים נפתחים בדפדפן. Netflix תמיד נפתחת דרך הקישור לאפליקציה, כי האתר שלה לא מנגן ב-iPhone. iOS עדיין יכול להעביר חלק מהאתרים לאפליקציה.',
  },
};

// MARK: - Small helpers

const escapeMap = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
const esc = (value) => String(value).replace(/[&<>"']/g, (c) => escapeMap[c]);

const timeFormat = new Intl.DateTimeFormat('he-IL', { hour: '2-digit', minute: '2-digit', hour12: false });
const dateFormat = new Intl.DateTimeFormat('he-IL', { weekday: 'long', day: 'numeric', month: 'long' });
const formatTime = (date = new Date()) => timeFormat.format(date);
const formatDate = (date = new Date()) => dateFormat.format(date);

/** Keeps a Hebrew prefix with the Latin name after it on one line (ב-Waze, ו-YouTube). */
const glue = (html) => html.replace(/([\u05D0-\u05EA])-(?=[A-Za-z0-9])/g, '$1-\u2060');

const clock = (className) => `<span class="clock ${className}" dir="ltr" data-clock>${formatTime()}</span>`;
const dateLine = (className) => `<span class="date ${className}" data-date>${formatDate()}</span>`;

let gradientCounter = 0;

// MARK: - Shared pieces

function serviceLink(service, className, inner, { preview = false } = {}) {
  const locked = model.isLocked(service);
  const favorite = model.isFavorite(service.id);
  const value = [locked ? 'נעול בנסיעה' : '', favorite ? 'מועדף' : ''].filter(Boolean).join(', ');
  const label = `${service.name}, ${service.subtitle}${value ? `. ${value}` : ''}`;
  const href = esc(launchURL(service, model.prefs.openMode));
  const focus = preview ? ' tabindex="-1"' : '';
  return `<a class="svc ${className}${locked ? ' is-locked' : ''}" href="${href}" target="_blank" rel="noopener noreferrer"
    data-role="tile" data-svc="${service.id}" aria-label="${esc(label)}"${focus}>${inner}</a>`;
}

function brandMark(theme) {
  return `<span class="brand-mark brand-${theme}" dir="ltr" aria-hidden="true">N</span>`;
}

function topButtons(theme, arrangeIcon, settingsIcon, preview) {
  const weight = theme === 'corsa' ? 2.4 : theme === 'noir' ? 1.7 : 1.4;
  const size = theme === 'pure' ? 22 : 20;
  const tab = preview ? ' tabindex="-1"' : '';
  return `<div class="top-buttons">
    <button class="icon-btn" data-action="open-arrange" aria-label="סידור ומועדפים"${tab}>${icon(arrangeIcon, { size, weight })}</button>
    <button class="icon-btn" data-action="open-settings" aria-label="הגדרות"${tab}>${icon(settingsIcon, { size, weight })}</button>
  </div>`;
}

function filterToggle(preview) {
  const tab = preview ? ' tabindex="-1"' : '';
  const option = (value, title) => {
    const selected = model.prefs.filter === value;
    return `<button class="filter-opt${selected ? ' is-selected' : ''}" data-action="filter" data-value="${value}"
      aria-pressed="${selected}"${tab}>${title}</button>`;
  };
  return `<div class="filter-row"><div class="filter" role="group" aria-label="אילו שירותים להציג">
    ${option('all', 'הכול')}<span class="filter-dot" aria-hidden="true">·</span>${option('favorites', 'מועדפים')}
  </div></div>`;
}

function emptyState(reason, preview) {
  const tab = preview ? ' tabindex="-1"' : '';
  const messages = {
    noFavorites: 'עדיין לא סימנת מועדפים.<br>אפשר לסמן במסך הסידור, או בלחיצה ארוכה על שירות.',
    favoritesHidden: 'כל המועדפים שלך מוסתרים.<br>אפשר להחזיר אותם במסך הסידור.',
    allHidden: 'כל השירותים מוסתרים.<br>אפשר להחזיר אותם במסך הסידור.',
  };
  const button = reason === 'noFavorites'
    ? `<button class="empty-btn" data-action="show-all"${tab}>הצג את כל השירותים</button>`
    : `<button class="empty-btn" data-action="open-arrange"${tab}>פתח את מסך הסידור</button>`;
  return `<div class="empty"><p>${messages[reason]}</p>${button}</div>`;
}

function safetyHint(status) {
  const messages = {
    driving: 'לנהג: השליטה הבטוחה היא במסך הרכב (CarPlay) ובכפתורי ההגה. וידאו נפתח רק בחניה.',
    passenger: 'מצב נוסע: וידאו פתוח באייפון בלבד, לנוסע שהמסך שלו לא נראה ממושב הנהג. במסך הרכב (CarPlay) וידאו נשאר חסום בנסיעה.',
    other: 'שירותי וידאו מיועדים לשימוש כשהרכב חונה בלבד. בזמן נסיעה, Waze ו-Google Maps זמינות ב-CarPlay דרך האפליקציות שלהן.',
  };
  const text = messages[status] ?? messages.other;
  return `<p class="safety-hint">${icon('shieldCheck', { size: 16, weight: 1.6 })}<span>${text}</span></p>`;
}

const versionFooter = () => `<p class="version" dir="ltr">NIV CAR MEDIA · ${WEB_VERSION}</p>`;
const favoriteMark = (size = 12) => `<span class="fav-mark">${icon('starFill', { size })}</span>`;
const navFavoriteBadge = () => `<span class="nav-fav-badge">${icon('starFill', { size: 9 })}</span>`;
const lockBadge = (size = 24) => `<span class="lock-badge" style="--size:${size}px">${icon('lockFill', { size: Math.round(size * 0.52) })}</span>`;
const noWatch = () => '<p class="muted-note">אין שירותי צפייה בתצוגה הזו.</p>';

/** A service icon in the shape language of a design (ThemedServiceIcon). */
function themedIcon(service, theme, size) {
  const glow = service.brand.glow;
  switch (theme) {
    case 'noir':
      return `<span class="ti ti-noir" style="--size:${size}px;--brand:${glow}">${serviceGlyph(service, { size: size * 0.4, color: 'var(--text)' })}<i class="ti-capsule"></i></span>`;
    case 'grandTouring':
      return `<span class="ti ti-gt" style="--size:${size}px">${serviceGlyph(service, { size: size * 0.46, color: glow })}</span>`;
    case 'corsa':
      return `<span class="ti ti-corsa chamfer" style="--size:${size}px;--brand:${glow};--cut:${(size * 0.22).toFixed(1)}px">${serviceGlyph(service, { size: size * 0.44, color: glow, weight: 2, condensed: true })}<i class="ti-stripe"></i></span>`;
    default:
      return `<span class="ti ti-pure" style="--size:${size}px">${serviceGlyph(service, { size: size * 0.6, variant: 'outline', weight: 1.3, color: 'var(--text)' })}</span>`;
  }
}

function layoutBackground(theme, moving) {
  const extra = theme === 'grandTouring' ? '<i class="ambient-strip"></i>' : '';
  return `<div class="layout-bg bg-${theme}${moving ? ' is-driving' : ''}" aria-hidden="true">${extra}</div>`;
}

// MARK: - Design 1: Noir

function noirLayout(preview) {
  const status = model.status;
  const moving = status === 'driving';
  const showClock = model.prefs.showClock;
  const chip = `<span class="noir-chip${moving ? ' is-moving' : ''}">${icon(STATUS[status].icon, { size: 15, weight: 1.8 })}${STATUS[status].title}</span>`;
  const drive = moving
    ? `<div class="noir-drive is-compact">${showClock ? clock('noir-clock-small') : ''}<span class="spacer"></span>${chip}</div>`
    : `<div class="noir-drive"><i class="noir-glow" aria-hidden="true"></i>${showClock ? clock('noir-clock') : ''}${dateLine('noir-date')}${chip}</div>`;
  const nav = model.navigationServices;
  const watch = model.watchServices;
  const watchTitle = { driving: 'צפייה · נפתחת רק בחניה', passenger: 'צפייה · פתוחה לנוסע' }[status] ?? 'צפייה';
  const navButton = (service) => serviceLink(service, `noir-nav-btn${moving ? ' is-large' : ''}`, `
      <span class="noir-nav-icon" style="--ring:${service.brand.glow}">${serviceGlyph(service, { size: moving ? 22 : 18, color: 'var(--text)' })}
        ${model.isFavorite(service.id) ? navFavoriteBadge() : ''}</span>
      <span class="noir-nav-text"><span class="name">${service.name}</span>${moving ? '' : '<span class="sub">גם ב-CarPlay</span>'}</span>`, { preview });
  const key = (service) => {
    const locked = model.isLocked(service);
    return serviceLink(service, 'noir-key', `
      <span class="noir-key-icon">${themedIcon(service, 'noir', 64)}${locked ? lockBadge(24) : ''}
        ${model.isFavorite(service.id) && !locked ? favoriteMark(12) : ''}</span>
      <span class="name">${service.name}</span>`, { preview });
  };
  const reason = model.emptyReason;
  return `<div class="layout layout-noir">
    ${layoutBackground('noir', moving)}
    <header class="top-strip">${brandMark('noir')}<span class="brand-word" dir="ltr">NIV CAR MEDIA</span><span class="spacer"></span>${topButtons('noir', 'grid', 'sliders', preview)}</header>
    ${drive}
    ${filterToggle(preview)}
    ${reason ? emptyState(reason, preview) : `
      ${nav.length ? `<h2 class="noir-head">ניווט</h2><div class="noir-nav${moving ? ' is-large' : ''}">${nav.map(navButton).join('')}</div>` : ''}
      <h2 class="noir-head is-watch${moving ? ' is-caution' : ''}">${watchTitle}</h2>
      ${watch.length ? `<div class="noir-keys">${watch.map(key).join('')}</div>` : noWatch()}`}
    ${model.prefs.showSafetyNotice ? safetyHint(status) : ''}
    ${versionFooter()}
  </div>`;
}

// MARK: - Design 2: Grand Touring

function grandTouringLayout(preview) {
  const status = model.status;
  const moving = status === 'driving';
  const showClock = model.prefs.showClock;
  const pillTitle = moving ? 'מצב נסיעה · בידור נעול' : STATUS[status].title;
  const pill = `<span class="gt-pill${moving ? ' is-moving' : ''}">${icon(moving ? 'lockFill' : STATUS[status].icon, { size: 14, weight: 1.8 })}${pillTitle}</span>`;
  const card = `<div class="gt-card${moving ? ' is-moving' : ''}">
      <i class="gt-card-light" aria-hidden="true"></i><i class="gt-card-edge" aria-hidden="true"></i>
      ${moving
        ? `<div class="gt-card-row">${showClock ? clock('gt-clock-small') : ''}<span class="spacer"></span>${pill}</div>`
        : `${showClock ? clock('gt-clock') : ''}${dateLine('gt-date')}${pill}`}
    </div>`;
  const nav = model.navigationServices;
  const watch = model.watchServices;
  const entTitle = { driving: 'בידור', passenger: 'בידור · פתוח לנוסע' }[status] ?? 'בידור · באישור חניה';
  const navItem = (service) => serviceLink(service, `gt-nav-item${moving ? ' is-large' : ''}`, `
      <span class="gt-chrome" style="--size:${moving ? 50 : 42}px">${serviceGlyph(service, { size: (moving ? 50 : 42) * 0.42, color: service.brand.glow })}
        ${model.isFavorite(service.id) ? navFavoriteBadge() : ''}</span>
      <span class="gt-nav-text"><span class="name">${moving && service.id === 'maps' ? 'Maps' : service.name}</span>${moving ? '' : '<span class="sub">גם ב-CarPlay</span>'}</span>`, { preview });
  const row = (service) => serviceLink(service, 'gt-row', `
      ${themedIcon(service, 'grandTouring', 40)}
      <span class="gt-row-text"><span class="name">${service.name}</span><span class="sub">${service.subtitle}</span></span>
      <span class="spacer"></span>${model.isFavorite(service.id) ? favoriteMark(12) : ''}
      <span class="chev">${icon('chevron', { size: 14, weight: 2.2 })}</span>`, { preview });
  const mini = (service) => serviceLink(service, 'gt-mini', themedIcon(service, 'grandTouring', 44), { preview });
  const entertainment = !watch.length ? noWatch() : moving
    ? `<div class="gt-collapsed"><div class="gt-collapsed-caption"><span class="title">${icon('lockFill', { size: 14 })}נעול בנסיעה</span><span class="sub">נפתח בחניה</span></div><div class="gt-minis">${watch.map(mini).join('')}</div></div>`
    : `<div class="gt-list">${watch.map(row).join('')}</div>`;
  const reason = model.emptyReason;
  const capsule = nav.map((service, index) => `${index ? '<i class="gt-divider" aria-hidden="true"></i>' : ''}${navItem(service)}`).join('');
  return `<div class="layout layout-gt">
    ${layoutBackground('grandTouring', moving)}
    <header class="top-strip">${brandMark('grandTouring')}<span class="brand-word" dir="ltr">NIV CAR MEDIA</span><span class="spacer"></span>${topButtons('grandTouring', 'lines', 'gear', preview)}</header>
    ${card}
    ${filterToggle(preview)}
    ${reason ? emptyState(reason, preview) : `
      ${nav.length ? `<h2 class="gt-label">ניווט</h2><div class="gt-capsule${moving ? ' is-large' : ''}">${capsule}</div>` : ''}
      <h2 class="gt-label is-ent">${entTitle}</h2>${entertainment}`}
    ${model.prefs.showSafetyNotice ? safetyHint(status) : ''}
    ${versionFooter()}
  </div>`;
}

// MARK: - Design 3: Corsa

/** The time as a rev counter: a 270° arc that fills with the minutes of the hour. */
function gaugeDial(diameter, progress, moving) {
  const id = `gauge-grad-${gradientCounter += 1}`;
  const c = diameter / 2;
  const r = diameter / 2 - 10;
  const point = (degrees, radius) => {
    const a = (degrees * Math.PI) / 180;
    return [c + radius * Math.cos(a), c + radius * Math.sin(a)];
  };
  const arc = (from, to, radius) => {
    const [x0, y0] = point(from, radius);
    const [x1, y1] = point(to, radius);
    return `M${x0.toFixed(2)} ${y0.toFixed(2)}A${radius} ${radius} 0 ${to - from > 180 ? 1 : 0} 1 ${x1.toFixed(2)} ${y1.toFixed(2)}`;
  };
  const fillEnd = moving ? '#FF5A1F' : '#FFC400';
  let ticks = '';
  for (let tick = 0; tick <= 60; tick += 1) {
    const degrees = 135 + (270 * tick) / 60;
    const major = tick % 5 === 0;
    const done = progress > 0 && tick / 60 <= progress;
    const [x0, y0] = point(degrees, r - 12);
    const [x1, y1] = point(degrees, r - (major ? 24 : 17));
    const color = done ? (major ? '#FFC400' : '#8A6A00') : (major ? '#5A5A5A' : '#2E2E2E');
    ticks += `<line x1="${x0.toFixed(2)}" y1="${y0.toFixed(2)}" x2="${x1.toFixed(2)}" y2="${y1.toFixed(2)}" stroke="${color}" stroke-width="${major ? 2.4 : 1.4}"/>`;
  }
  let fill = '';
  if (progress > 0) {
    const [tx, ty] = point(135 + 270 * progress, r);
    fill = `<path d="${arc(135, 135 + 270 * progress, r)}" stroke="url(#${id})" stroke-width="7" fill="none"/>
      <circle cx="${tx.toFixed(2)}" cy="${ty.toFixed(2)}" r="6.5" fill="#fff" stroke="${fillEnd}" stroke-width="2.5"/>`;
  }
  return `<svg class="gauge-dial" width="${diameter}" height="${diameter}" viewBox="0 0 ${diameter} ${diameter}" aria-hidden="true">
    <defs><linearGradient id="${id}" gradientUnits="userSpaceOnUse" x1="0" y1="${diameter}" x2="${diameter}" y2="0">
      <stop offset="0" stop-color="#FF9F00"/><stop offset="1" stop-color="${fillEnd}"/></linearGradient></defs>
    <path d="${arc(135, 405, r)}" stroke="#222" stroke-width="7" fill="none"/>${fill}${ticks}</svg>`;
}

function gaugeProgress() {
  return model.prefs.showClock ? new Date().getMinutes() / 60 : 0;
}

function corsaLayout(preview) {
  const status = model.status;
  const moving = status === 'driving';
  const showClock = model.prefs.showClock;
  const diameter = moving ? 250 : 236;
  const nav = model.navigationServices;
  const watch = model.watchServices;
  const entTitle = { driving: 'בידור · נפתח בחניה', passenger: 'בידור · פתוח לנוסע' }[status] ?? 'בידור · באישור חניה';
  const strip = moving
    ? `<div class="corsa-hazard chamfer" style="--cut:12px"><span class="corsa-drive" dir="ltr">DRIVE</span><span class="corsa-hazard-text">בנסיעה · בידור נעול</span></div>`
    : '<div class="racing-stripes" aria-hidden="true"><i></i><i></i><i></i><b></b></div>';
  const gauge = `<div class="corsa-gauge" style="--d:${diameter}px" dir="ltr" role="img" aria-label="${esc(STATUS[status].title)}">
      <div data-gauge data-diameter="${diameter}" data-moving="${moving}">${gaugeDial(diameter, gaugeProgress(), moving)}</div>
      <i class="corsa-hub"></i>
      <div class="corsa-hub-text">${showClock ? clock('corsa-clock') : ''}<span class="corsa-code${moving ? ' is-moving' : ''}${showClock ? '' : ' is-large'}">${STATUS[status].code}</span></div>
    </div>`;
  const label = (title) => `<h2 class="corsa-label"><i aria-hidden="true"></i>${title}</h2>`;
  const navButton = (service) => serviceLink(service, `corsa-nav${moving ? ' is-large' : ''}`, `
      <span class="corsa-nav-inner" dir="ltr">${serviceGlyph(service, { size: moving ? 22 : 19, color: service.brand.glow, weight: 2.2, condensed: true })}
        <span class="name">${service.id === 'maps' ? 'MAPS' : service.name.toUpperCase()}</span>${model.isFavorite(service.id) ? favoriteMark(10) : ''}</span>`, { preview });
  const tile = (service) => {
    const locked = model.isLocked(service);
    return serviceLink(service, `corsa-tile chamfer${moving ? ' is-tall' : ''}`, `
      <i class="corsa-tile-stripe" style="background:${service.brand.glow}"></i>
      <span class="corsa-tile-glyph">${serviceGlyph(service, { size: 20, color: service.brand.glow, weight: 2.2, condensed: true })}</span>
      <span class="name${service.id === 'channel13' ? ' no-track' : ''}">${service.name.toUpperCase()}</span>
      <span class="spacer"></span>${locked ? `<span class="corsa-lock">${icon('lockFill', { size: 14 })}</span>` : model.isFavorite(service.id) ? favoriteMark(12) : ''}`, { preview });
  };
  const reason = model.emptyReason;
  return `<div class="layout layout-corsa">
    ${layoutBackground('corsa', moving)}
    <header class="top-strip">${brandMark('corsa')}<span class="brand-word" dir="ltr">NIV CAR MEDIA</span><span class="spacer"></span>${topButtons('corsa', 'gridFill', 'gearFill', preview)}</header>
    ${strip}
    ${gauge}
    <div class="corsa-date">${dateLine('')}</div>
    ${filterToggle(preview)}
    ${reason ? emptyState(reason, preview) : `
      ${nav.length ? `${label('ניווט')}<div class="corsa-navs">${nav.map(navButton).join('')}</div>` : ''}
      ${label(entTitle)}
      ${watch.length ? `<div class="corsa-tiles">${watch.map(tile).join('')}</div>` : noWatch()}`}
    ${model.prefs.showSafetyNotice ? safetyHint(status) : ''}
    ${versionFooter()}
  </div>`;
}

// MARK: - Design 4: Pure

function pureLayout(preview) {
  const status = model.status;
  const moving = status === 'driving';
  const showClock = model.prefs.showClock;
  const dotTitle = moving ? 'בנסיעה · צפייה נעולה' : STATUS[status].title;
  const dot = `<span class="pure-dot${moving ? ' is-moving' : ''}"><i></i>${dotTitle}</span>`;
  const clockBlock = moving
    ? `<div class="pure-clock-row">${showClock ? clock('pure-clock-small') : ''}<span class="spacer"></span>${dot}</div>`
    : `<div class="pure-clock-block">${showClock ? clock('pure-clock') : ''}<div class="pure-date-row">${dateLine('pure-date')}<span class="spacer"></span>${dot}</div></div>`;
  const nav = model.navigationServices;
  const watch = model.watchServices;
  const module = (service) => serviceLink(service, `pure-nav${moving ? ' is-moving' : ''}`, `
      <span class="pure-nav-top">${serviceGlyph(service, { size: moving ? 30 : 26, variant: 'outline', weight: 1.3, color: 'var(--text)' })}<span class="spacer"></span>
        ${model.isFavorite(service.id) ? favoriteMark(11) : ''}${moving ? '' : `<span class="pure-arrow">${icon('arrowUpForward', { size: 17, weight: 1.3 })}</span>`}</span>
      <span class="name">${service.name}</span>${moving ? '' : '<span class="sub">ניווט · גם ב-CarPlay</span>'}`, { preview });
  const dockTitle = { driving: 'צפייה נפתחת רק בחניה', passenger: 'צפייה · פתוחה לנוסע' }[status] ?? 'צפייה · באישור חניה';
  const dockItem = (service) => {
    const locked = model.isLocked(service);
    return serviceLink(service, 'pure-dock-item', `
      <span class="pure-dock-glyph">${serviceGlyph(service, { size: 22, variant: 'outline', weight: 1.3, color: 'var(--text)' })}${model.isFavorite(service.id) && !locked ? '<i class="pure-fav-dot"></i>' : ''}</span>
      <span class="pure-dock-name">${locked ? icon('lock', { size: 10, weight: 2 }) : ''}<span>${service.name}</span></span>`, { preview });
  };
  const reason = model.emptyReason;
  const dock = reason ? '' : `<div class="pure-dock-wrap"><div class="pure-dock">
      <p class="pure-dock-title${moving ? ' is-moving' : ''}">${moving ? icon('lock', { size: 12, weight: 1.8 }) : ''}${dockTitle}</p>
      <div class="pure-dock-bar">${watch.length ? watch.map(dockItem).join('') : noWatch()}</div></div></div>`;
  return `<div class="layout layout-pure${reason ? '' : ' has-dock'}">
    ${layoutBackground('pure', moving)}
    <header class="pure-top"><span class="pure-word" dir="ltr">niv car media</span><span class="spacer"></span>${topButtons('pure', 'grid', 'gear', preview)}</header>
    ${clockBlock}
    ${filterToggle(preview)}
    ${reason ? emptyState(reason, preview) : nav.length ? `<div class="pure-navs">${nav.map(module).join('')}</div>` : ''}
    ${model.prefs.showSafetyNotice ? safetyHint(status) : ''}
    ${versionFooter()}
    ${dock}
  </div>`;
}

const LAYOUTS = { noir: noirLayout, grandTouring: grandTouringLayout, corsa: corsaLayout, pure: pureLayout };

function layoutFor(theme, preview = false) {
  return (LAYOUTS[theme] ?? LAYOUTS[DEFAULT_THEME])(preview);
}

// MARK: - Bars above the home screen

function topBars() {
  let html = '';
  if (ui.simulating) {
    html += `<div class="sim-bar" role="status">
      <span class="sim-text">${icon('gauge', { size: 16, weight: 1.7 })}<span><b>הדמיית נסיעה</b> · האתר לא מזהה נסיעה אמיתית</span></span>
      <button class="bar-btn" data-action="sim-off">סיום נסיעה</button></div>`;
  }
  if (model.isPassengerMode) {
    html += `<div class="passenger-bar">
      <span class="pb-icon">${icon('person', { size: 16 })}</span>
      <span class="pb-text"><b>מצב נוסע</b><small>וידאו פתוח באייפון · לנוסע בלבד</small></span>
      <button class="bar-btn" data-action="declare-driver" aria-describedby="pb-hint">אני הנהג</button>
      <span id="pb-hint" class="visually-hidden">מסיים את מצב הנוסע ונועל את הווידאו עד סוף הנסיעה.</span></div>`;
  }
  return html ? `<div class="top-bars">${html}</div>` : '';
}

// MARK: - Settings

function section({ header = '', footer = '', rows }) {
  return `<section class="form-section">${header ? `<h3 class="form-header">${header}</h3>` : ''}
    <div class="form-card">${rows.join('')}</div>${footer ? `<p class="form-footer">${footer}</p>` : ''}</section>`;
}

/** The whole row is the switch: a large target, as in an iOS list. */
function toggleRow(title, key, on) {
  return `<button class="form-row is-toggle" role="switch" aria-checked="${on}" data-action="toggle" data-key="${key}">
    <span class="form-label">${title}</span><span class="switch" aria-hidden="true"><i></i></span></button>`;
}

function valueRow(title, value, iconName = '') {
  return `<div class="form-row"><span class="form-label">${iconName ? icon(iconName, { size: 20, weight: 1.6, className: 'row-icon' }) : ''}${title}</span><span class="form-value">${value}</span></div>`;
}

function drivingTitle() {
  if (model.isPassengerMode) return 'בנסיעה (הדמיה) – מצב נוסע, וידאו פתוח';
  if (model.drivingState === 'driving') return 'בנסיעה (הדמיה) – וידאו חסום';
  if (model.drivingState === 'parked') return 'חונה';
  return 'לא ידוע – נדרש אישור חניה';
}

function settingsMain() {
  const info = THEME_INFO[model.prefs.theme];
  const openMode = model.prefs.openMode;
  return [
    section({
      header: 'עיצוב',
      footer: 'ארבעה עיצובים לבחירה. העיצוב משנה רק את המראה, לא את הבטיחות.',
      rows: [`<button class="form-row is-link" data-action="settings-theme"><span class="form-label">${icon('palette', { size: 20, weight: 1.6, className: 'row-icon' })}בחירת עיצוב</span>
        <span class="form-value" dir="auto">${info.number} · ${info.name}</span><span class="chev">${icon('chevron', { size: 14, weight: 2.2 })}</span></button>`],
    }),
    section({
      header: 'פתיחת שירותים',
      footer: `${OPEN_MODE_INFO[openMode].explanation}<br>באפליקציה יש גם דפדפן פנימי. באתר אין: שירותים כמו YouTube לא מאפשרים להציג אותם בתוך אתר אחר.`,
      rows: Object.entries(OPEN_MODE_INFO).map(([mode, item]) => `<button class="form-row is-choice" role="radio" aria-checked="${mode === openMode}" data-action="open-mode" data-value="${mode}">
        <span class="form-label">${item.title}</span>${mode === openMode ? `<span class="check">${icon('check', { size: 18, weight: 2.4 })}</span>` : ''}</button>`),
    }),
    section({
      header: 'תצוגה',
      rows: [toggleRow('הצג שעון', 'showClock', model.prefs.showClock), toggleRow('הצג הודעת בטיחות', 'showSafetyNotice', model.prefs.showSafetyNotice)],
    }),
    section({
      header: 'בטיחות',
      footer: 'כשלא ידוע שהרכב בנסיעה, אין בכך הוכחה שהוא חונה, ולכן כל פתיחת וידאו דורשת אישור חניה. כך גם באפליקציה כשאין לה חיישן.<br>באפליקציה, החיישנים של האייפון מזהים נסיעה. לאתר אין גישה אליהם, ולכן כאן מצב הנסיעה הוא תמיד „לא ידוע”, אלא אם מפעילים את הדמיית הנסיעה.',
      rows: [
        `<div class="form-row"><span class="form-label">${icon('shieldLock', { size: 20, weight: 1.6, className: 'row-icon' })}וידאו נפתח רק לאחר אישור שהרכב חונה</span></div>`,
        valueRow('מצב נסיעה', drivingTitle()),
        valueRow('זיהוי נסיעה', 'לא זמין באתר'),
      ],
    }),
    section({
      header: 'הדמיית נסיעה (רק באתר)',
      footer: 'המתג מדמה נסיעה, כדי לבדוק את המסכים של מצב נהג ומצב נוסע. הוא לא מזהה נסיעה אמיתית. כיבוי המתג מסיים את הנסיעה ומבטל את מצב הנוסע. בכל כניסה לאתר ההדמיה כבויה.',
      rows: [toggleRow('הדמיית נסיעה', 'simulating', ui.simulating)],
    }),
    section({
      header: 'נהג ונוסע',
      footer: 'כשמקישים על וידאו בזמן נסיעה, האתר שואל אם אתה הנהג. נהג: הווידאו נעול עד סוף הנסיעה. נוסע שמאשר: כל ששת השירותים נפתחים באייפון עד סוף הנסיעה, והכפתור „אני הנהג” נועל אותם שוב מיד. במסך הרכב (CarPlay) וידאו נשאר חסום בנסיעה.<br>התשובה לא נשמרת, והיא לא הוכחה: אי אפשר לדעת מי מחזיק בטלפון או אם המסך נראה לנהג. כשהשאלה כבויה, כל מי שמשתמש באתר בנסיעה נחשב לנהג.',
      rows: [toggleRow('לשאול „האם אתה הנהג?” בזמן נסיעה', 'asksIfDriver', model.prefs.asksIfDriver)],
    }),
    section({
      header: 'משוב',
      footer: 'Safari באייפון לא מאפשר לאתרים להפעיל רטט. ברטט אפשר להשתמש רק באפליקציה.',
      rows: [valueRow('רטט במגע', 'לא זמין באתר')],
    }),
    section({ rows: [`<button class="form-row is-destructive" data-action="reset-ask">איפוס כל ההגדרות</button>`] }),
    section({
      header: 'אודות',
      rows: [
        valueRow('גרסה', `<span dir="ltr">${WEB_VERSION}</span>`),
        valueRow('מבוססת על האפליקציה', `<span dir="ltr">${APP_VERSION}</span>`),
        `<div class="form-row is-stacked"><span class="form-label">CarPlay</span><span class="form-value">האתר לא מופיע במסך הרכב. Waze ו-Google Maps זמינות ב-CarPlay דרך האפליקציות שלהן.</span></div>`,
        `<div class="form-row is-stacked"><span class="form-label">${icon('share', { size: 20, weight: 1.6, className: 'row-icon' })}הוספה למסך הבית</span><span class="form-value">ב-Safari: כפתור השיתוף ← „הוספה למסך הבית”. האתר ייפתח כמו אפליקציה, במסך מלא.</span></div>`,
        `<div class="form-row is-stacked"><span class="form-label">שמירה</span><span class="form-value">העיצוב, המועדפים, הסדר וההגדרות נשמרים בדפדפן הזה בלבד, ונשארים גם אחרי סגירת האתר. באפליקציה ובדפדפן אחר הם נפרדים.</span></div>`,
      ],
    }),
  ].join('');
}

function themePicker() {
  const cards = THEMES.map((theme) => {
    const info = THEME_INFO[theme];
    const selected = model.prefs.theme === theme;
    // The live preview holds links and buttons of its own, so it sits beside
    // the card's button, never inside it; the button's tap area covers the card.
    return `<div class="theme-card${selected ? ' is-selected' : ''}">
      <div class="preview-frame theme-${theme}" aria-hidden="true">
        <div class="preview-scale is-preview" inert>${layoutFor(theme, true)}</div>
        ${selected ? `<span class="preview-check">${icon('check', { size: 14, weight: 3 })}</span>` : ''}
      </div>
      <button class="theme-card-btn" data-action="choose-theme" data-value="${theme}"
        aria-pressed="${selected}" aria-label="${esc(`עיצוב ${info.number}, ${info.name}. ${info.tagline}`)}">
        <span class="theme-card-title"><span class="num theme-${theme}">${info.number}</span><span class="nm" dir="ltr">${info.name}</span>${theme === DEFAULT_THEME ? '<span class="def">ברירת מחדל</span>' : ''}</span>
        <span class="theme-card-tag">${info.tagline}</span>
      </button>
    </div>`;
  }).join('');
  return `<p class="picker-intro">העיצוב משנה רק את המראה. השירותים, המועדפים ומנגנוני הבטיחות זהים בכל ארבעת העיצובים.</p>
    <div class="theme-grid">${cards}</div>`;
}

// MARK: - Arrange

function arrangeList() {
  const rows = model.allServicesInOrder.map((service, index) => {
    const visible = !model.isHidden(service.id);
    const favorite = model.isFavorite(service.id);
    return `<li class="arrange-row${visible ? '' : ' is-hidden'}" data-index="${index}" data-svc="${service.id}">
      <span class="arrange-icon">${themedIcon(service, model.prefs.theme, 38)}</span>
      <span class="arrange-text"><span class="name">${service.name}</span><span class="sub">${service.subtitle}</span></span>
      <button class="arrange-btn${favorite ? ' is-on' : ''}" data-action="arrange-fav" data-svc="${service.id}" aria-pressed="${favorite}"
        aria-label="${esc(favorite ? `הסר את ${service.name} מהמועדפים` : `הוסף את ${service.name} למועדפים`)}">${icon(favorite ? 'starFill' : 'star', { size: 21, weight: 1.6 })}</button>
      <button class="arrange-btn is-eye${visible ? ' is-on' : ''}" data-action="arrange-hide" data-svc="${service.id}"
        aria-label="${esc(visible ? `הסתר את ${service.name} ממסך הבית` : `הצג את ${service.name} במסך הבית`)}">${icon(visible ? 'eye' : 'eyeSlash', { size: 22, weight: 1.6 })}</button>
      <button class="arrange-handle" data-handle aria-label="${esc(`שינוי מיקום של ${service.name}. אפשר לגרור, או להשתמש בחצים למעלה ולמטה`)}">${icon('lines', { size: 20, weight: 1.8 })}</button>
    </li>`;
  }).join('');
  return `<section class="form-section"><ul class="form-card arrange-list" id="arrange-list">${rows}</ul>
      <p class="form-footer">גרור את הידית כדי לשנות את הסדר. ★ מסמן מועדף. אפליקציה מוסתרת לא תופיע במסך הבית.</p></section>
    ${section({ rows: [`<button class="form-row is-tint" data-action="arrange-reset"><span class="form-label">${icon('reset', { size: 20, weight: 1.8, className: 'row-icon' })}החזר לסדר המקורי</span></button>`] })}`;
}

// MARK: - Page sheets (settings, arrange)

function sheetBar(title, { back = false } = {}) {
  return `<header class="sheet-bar">
    <span class="sheet-side">${back ? `<button class="sheet-back" data-action="settings-back">${icon('chevron', { size: 17, weight: 2.4, className: 'back' })}הגדרות</button>` : ''}</span>
    <h1 class="sheet-title" id="sheet-title">${title}</h1>
    <span class="sheet-side is-end"><button class="sheet-done" data-action="close-modal">סיום</button></span>
  </header>`;
}

function modalHTML() {
  if (ui.modal === 'arrange') {
    return `${sheetBar('סידור האפליקציות')}<div class="sheet-scroll">${arrangeList()}</div>`;
  }
  if (ui.settingsPage === 'theme') {
    return `${sheetBar('בחירת עיצוב', { back: true })}<div class="sheet-scroll">${themePicker()}</div>`;
  }
  return `${sheetBar('הגדרות')}<div class="sheet-scroll">${settingsMain()}</div>`;
}

let modalKey = '';

function syncModal() {
  if (!ui.modal) {
    if (modalRoot.firstElementChild) closeLayer(modalRoot);
    modalKey = '';
    document.body.classList.remove('has-modal');
    return;
  }
  document.body.classList.add('has-modal');
  const key = `${ui.modal}:${ui.settingsPage}`;
  let sheet = modalRoot.querySelector('.page-sheet');
  if (!sheet || modalRoot.firstElementChild?.classList.contains('is-closing')) {
    modalRoot.innerHTML = `<div class="layer is-modal"><div class="scrim" data-action="close-modal"></div>
      <section class="page-sheet" role="dialog" aria-modal="true" aria-labelledby="sheet-title"></section></div>`;
    sheet = modalRoot.querySelector('.page-sheet');
    sheet.innerHTML = glue(modalHTML());
    openLayer(modalRoot);
    modalKey = key;
    sizePreviews();
    focusFirst(sheet);
    return;
  }
  const scroll = sheet.querySelector('.sheet-scroll');
  const keepScroll = key === modalKey && scroll ? scroll.scrollTop : 0;
  const direction = key === modalKey ? '' : ui.settingsPage === 'theme' ? 'push' : 'pop';
  sheet.innerHTML = glue(modalHTML());
  const nextScroll = sheet.querySelector('.sheet-scroll');
  if (nextScroll) nextScroll.scrollTop = keepScroll;
  if (direction && !reduceMotion.matches) {
    nextScroll?.classList.add(`is-${direction}`);
  }
  modalKey = key;
  sizePreviews();
}

/** Scales each live preview to its card. */
function sizePreviews() {
  for (const frame of document.querySelectorAll('.preview-frame')) {
    const scale = frame.clientWidth / 390;
    if (scale > 0) frame.style.setProperty('--s', scale.toFixed(4));
  }
}

// MARK: - The driving-safety sheet

function sheetButton(title, kind, attrs) {
  return `<button class="sheet-btn is-${kind}" ${attrs}>${title}</button>`;
}

function promptHTML(prompt) {
  if (prompt.kind === 'askIfDriver') {
    const service = prompt.service;
    return `<div class="prompt-icon is-caution">${icon('steering', { size: 28, weight: 1.8 })}</div>
      <h2 class="prompt-title" id="prompt-title">האם אתה הנהג?</h2>
      <div class="prompt-body"><p>מצב נסיעה פעיל (הדמיה), ו-${service.name} הוא שירות וידאו.</p>
        <p>התשובה תקפה רק לנסיעה הזו ולא נשמרת. אי אפשר לדעת מי מחזיק בטלפון, ולכן האתר סומך על התשובה שלך.</p></div>
      <div class="prompt-actions">
        ${sheetButton('כן, אני הנהג', 'primary', `data-action="driver-yes" data-svc="${service.id}"`)}
        ${sheetButton('לא, אני נוסע', 'secondary', `data-action="driver-no" data-svc="${service.id}"`)}
        ${sheetButton('ביטול', 'plain', 'data-action="prompt-dismiss"')}
      </div>`;
  }
  if (prompt.kind === 'confirmPassenger') {
    const service = prompt.service;
    const href = esc(launchURL(service, model.prefs.openMode));
    return `<div class="prompt-icon is-accent">${icon('personCheck', { size: 28, weight: 1.8 })}</div>
      <h2 class="prompt-title" id="prompt-title">אישור נוסע</h2>
      <div class="prompt-body"><p class="is-strong">אני לא הנהג, ומסך הטלפון לא נראה ממושב הנהג. צפייה של הנהג בזמן נסיעה מסוכנת ואסורה על פי חוק.</p></div>
      <p class="prompt-note">${icon('info', { size: 18, weight: 1.6 })}<span>האישור פותח את ${service.name} ואת כל השירותים באייפון עד סוף הנסיעה, בלי שאלות נוספות. במסך הרכב (CarPlay) וידאו נשאר חסום בנסיעה. אם הטלפון עובר לנהג, הקש „אני הנהג” והווידאו יינעל מיד.</span></p>
      <div class="prompt-actions">
        <a class="sheet-btn is-primary" href="${href}" target="_blank" rel="noopener noreferrer" data-open="passenger" data-svc="${service.id}">אישור, אני נוסע</a>
        ${sheetButton('ביטול', 'plain', 'data-action="prompt-dismiss"')}
      </div>`;
  }
  const notice = prompt.notice;
  const alternatives = model.navigationAlternatives.map((service) => `<a class="alt-btn" href="${esc(launchURL(service, model.prefs.openMode))}"
      target="_blank" rel="noopener noreferrer" data-open="alternative" data-svc="${service.id}" aria-label="${esc(`פתח את ${service.name}`)}">
      ${themedIcon(service, model.prefs.theme, 40)}<span class="alt-text"><span class="name">${service.name}</span><span class="sub">פתח ניווט</span></span>
      <span class="spacer"></span><span class="chev">${icon('chevron', { size: 14, weight: 2.2 })}</span></a>`).join('');
  return `<div class="prompt-icon is-caution">${icon('lockFill', { size: 26 })}</div>
    <h2 class="prompt-title" id="prompt-title">${esc(notice.title)}</h2>
    <div class="prompt-body"><p>${esc(notice.message)}</p></div>
    ${alternatives ? `<h3 class="prompt-sub">ניווט זמין עכשיו</h3><div class="alt-list">${alternatives}</div>` : ''}
    <div class="prompt-actions">${sheetButton('סגירה', 'secondary', 'data-action="prompt-dismiss"')}</div>`;
}

let promptKey = '';

function syncPrompt() {
  const prompt = model.drivingPrompt;
  if (!prompt) {
    if (promptRoot.firstElementChild) closeLayer(promptRoot);
    promptKey = '';
    return;
  }
  const key = `${prompt.kind}:${prompt.service?.id ?? prompt.notice?.serviceId}:${model.prefs.theme}`;
  if (key === promptKey && promptRoot.firstElementChild && !promptRoot.firstElementChild.classList.contains('is-closing')) return;
  const existing = promptRoot.querySelector('.prompt-sheet');
  if (existing && !promptRoot.firstElementChild.classList.contains('is-closing')) {
    const content = existing.querySelector('.prompt-content');
    content.innerHTML = glue(promptHTML(prompt));
    if (!reduceMotion.matches) {
      content.classList.remove('is-swap');
      void content.offsetWidth;
      content.classList.add('is-swap');
    }
  } else {
    promptRoot.innerHTML = `<div class="layer is-prompt"><div class="scrim" data-action="prompt-dismiss"></div>
      <section class="prompt-sheet" role="dialog" aria-modal="true" aria-labelledby="prompt-title">
        ${layoutBackground(model.prefs.theme, true)}<span class="grabber" aria-hidden="true"></span>
        <div class="prompt-scroll"><div class="prompt-content">${glue(promptHTML(prompt))}</div></div></section></div>`;
    openLayer(promptRoot);
  }
  promptKey = key;
  focusFirst(promptRoot.querySelector('.prompt-content'));
}

// MARK: - Dialogs: parked confirmation, reset, alerts, the favorite menu

function dialogHTML() {
  const parked = model.parkedConfirmation;
  if (parked) {
    const href = esc(launchURL(parked, model.prefs.openMode));
    return { key: `parked:${parked.id}`, html: `<div class="scrim" data-action="parked-cancel"></div>
      <div class="action-sheet" role="alertdialog" aria-modal="true" aria-labelledby="as-title" aria-describedby="as-msg">
        <div class="as-group"><div class="as-head"><h2 id="as-title">השירות מיועד לשימוש כשהרכב חונה</h2>
          <p id="as-msg">אין לצפות בתוכן וידאו בזמן נהיגה. אם הרכב אינו חונה בבטחה, בחר בביטול.</p></div>
          <a class="as-btn" href="${href}" target="_blank" rel="noopener noreferrer" data-open="parked" data-svc="${parked.id}">אני מאשר שהרכב חונה – פתח את ${parked.name}</a></div>
        <div class="as-group"><button class="as-btn is-cancel" data-action="parked-cancel">ביטול</button></div>
      </div>` };
  }
  const alert = model.alertNotice;
  if (alert) {
    return { key: `alert:${alert.kind}`, html: `<div class="scrim"></div>
      <div class="alert" role="alertdialog" aria-modal="true" aria-labelledby="al-title" aria-describedby="al-msg">
        <div class="al-body"><h2 id="al-title">${esc(alert.title)}</h2><p id="al-msg">${esc(alert.message)}</p></div>
        <button class="al-btn" data-action="alert-ok">הבנתי</button></div>` };
  }
  if (ui.confirmReset) {
    return { key: 'reset', html: `<div class="scrim" data-action="reset-cancel"></div>
      <div class="action-sheet" role="alertdialog" aria-modal="true" aria-labelledby="as-title" aria-describedby="as-msg">
        <div class="as-group"><div class="as-head"><h2 id="as-title">לאפס את כל ההגדרות?</h2>
          <p id="as-msg">המועדפים, הסדר וההעדפות יחזרו לברירת המחדל, והעיצוב יחזור לעיצוב 1 (Noir).</p></div>
          <button class="as-btn is-destructive" data-action="reset-confirm">איפוס</button></div>
        <div class="as-group"><button class="as-btn is-cancel" data-action="reset-cancel">ביטול</button></div>
      </div>` };
  }
  if (ui.menu) {
    const service = serviceById(ui.menu.id);
    const favorite = model.isFavorite(service.id);
    const width = 250;
    const left = Math.min(Math.max(ui.menu.x - width / 2, 12), window.innerWidth - width - 12);
    const top = Math.min(ui.menu.y + 14, window.innerHeight - 90);
    return { key: `menu:${service.id}`, html: `<div class="scrim is-clear" data-action="menu-close"></div>
      <div class="ctx-menu" role="menu" style="left:${left}px;top:${top}px;width:${width}px">
        <button class="ctx-item" role="menuitem" data-action="menu-fav" data-svc="${service.id}">
          <span>${favorite ? 'הסר מהמועדפים' : 'הוסף למועדפים'}</span>${icon(favorite ? 'starSlash' : 'star', { size: 20, weight: 1.6 })}</button>
      </div>` };
  }
  return null;
}

let dialogKey = '';

function syncDialog() {
  const next = dialogHTML();
  if (!next) {
    if (dialogRoot.firstElementChild) closeLayer(dialogRoot);
    dialogKey = '';
    return;
  }
  if (next.key === dialogKey && dialogRoot.firstElementChild && !dialogRoot.firstElementChild.classList.contains('is-closing')) return;
  dialogRoot.innerHTML = `<div class="layer is-dialog">${glue(next.html)}</div>`;
  openLayer(dialogRoot);
  dialogKey = next.key;
  focusFirst(dialogRoot.querySelector('.action-sheet, .alert, .ctx-menu'));
}

// MARK: - Layers

function openLayer(root) {
  const layer = root.firstElementChild;
  if (!layer) return;
  if (reduceMotion.matches) {
    layer.classList.add('is-open');
    return;
  }
  requestAnimationFrame(() => requestAnimationFrame(() => layer.classList.add('is-open')));
}

function closeLayer(root) {
  const layer = root.firstElementChild;
  if (!layer || layer.classList.contains('is-closing')) return;
  layer.classList.add('is-closing');
  layer.classList.remove('is-open');
  const remove = () => { if (layer.parentNode === root) root.removeChild(layer); };
  if (reduceMotion.matches) remove();
  else setTimeout(remove, 380);
}

function focusFirst(container) {
  if (!container) return;
  const target = container.querySelector('button, a[href], [tabindex]:not([tabindex="-1"])');
  if (target) target.focus({ preventScroll: true });
}

// MARK: - Rendering

function applyTheme() {
  const theme = model.prefs.theme;
  document.documentElement.dataset.theme = theme;
  const colors = { noir: '#040507', grandTouring: '#06080F', corsa: '#050505', pure: '#0E0F11' };
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', colors[theme] ?? colors.noir);
}

function renderHome() {
  applyTheme();
  const bars = topBars();
  appRoot.classList.toggle('has-bars', Boolean(bars));
  appRoot.innerHTML = glue(`${bars}${layoutFor(model.prefs.theme)}`);
  // The bars stay on top while scrolling; the page below them still fills the screen.
  const barsElement = appRoot.querySelector('.top-bars');
  appRoot.style.setProperty('--bars-h', `${barsElement ? barsElement.offsetHeight : 0}px`);
}

function renderAll() {
  renderHome();
  syncModal();
  syncPrompt();
  syncDialog();
}

const ANIMATED = new Set(['driving', 'theme', 'filter', 'passenger']);
let pending = null;

/** Renders on the next frame, so a link that was just tapped stays in the
 * page until the browser has followed it. */
function scheduleRender(reason = '') {
  if (pending) {
    if (ANIMATED.has(reason)) pending.animate = true;
    return;
  }
  pending = { animate: ANIMATED.has(reason) };
  requestAnimationFrame(() => {
    const { animate } = pending;
    pending = null;
    if (animate && document.startViewTransition && !reduceMotion.matches) {
      // A skipped transition (for example the screen rotated) still renders;
      // only the animation is lost, so its rejections are not errors.
      const transition = document.startViewTransition(renderAll);
      transition.ready.catch(() => {});
      transition.finished.catch(() => {});
    } else {
      renderAll();
    }
  });
}

model.subscribe((reason) => scheduleRender(reason));

// MARK: - Opening services

/** The tap result says what may open. The tapped element is a real link, so
 * when the address matches, the browser follows it: iOS then sees a real tap
 * on a real link, which it can hand to the service's app. */
function followOrOpen(event, element, result) {
  if (!result) {
    event.preventDefault();
    return;
  }
  const href = element.getAttribute('href') ? new URL(element.getAttribute('href'), location.href).href : '';
  if (href !== new URL(result.url).href) {
    event.preventDefault();
    window.open(result.url, '_blank', 'noopener');
  }
}

// MARK: - Events

let press = null;
/** A long press opened the menu: the click that may follow must not open the service. */
let longPressed = false;

function openFavoriteMenu(id, x, y) {
  ui.menu = { id, x, y };
  longPressed = true;
  scheduleRender();
}

// Lets iOS Safari show :active press states.
document.addEventListener('touchstart', () => {}, { passive: true });

document.addEventListener('pointerdown', (event) => {
  longPressed = false;
  const tile = event.target.closest('[data-role="tile"]');
  if (!tile || tile.closest('[inert]') || event.button > 0) return;
  const { clientX: x, clientY: y } = event;
  press = {
    tile, x, y,
    timer: setTimeout(() => {
      press = null;
      openFavoriteMenu(tile.dataset.svc, x, y);
    }, 520),
  };
}, { passive: true });

function cancelPress() {
  if (press) clearTimeout(press.timer);
  press = null;
}

document.addEventListener('pointermove', (event) => {
  if (press && Math.hypot(event.clientX - press.x, event.clientY - press.y) > 10) cancelPress();
}, { passive: true });
document.addEventListener('pointerup', cancelPress, { passive: true });
document.addEventListener('pointercancel', cancelPress, { passive: true });
document.addEventListener('scroll', cancelPress, { passive: true, capture: true });

document.addEventListener('contextmenu', (event) => {
  const tile = event.target.closest('[data-role="tile"]');
  if (!tile || tile.closest('[inert]')) return;
  event.preventDefault();
  cancelPress();
  openFavoriteMenu(tile.dataset.svc, event.clientX, event.clientY);
});

const ACTIONS = {
  'open-settings': () => { ui.modal = 'settings'; ui.settingsPage = 'main'; },
  'open-arrange': () => { ui.modal = 'arrange'; },
  'close-modal': () => { ui.modal = null; ui.settingsPage = 'main'; },
  'settings-theme': () => { ui.settingsPage = 'theme'; },
  'settings-back': () => { ui.settingsPage = 'main'; },
  filter: (el) => model.setFilter(el.dataset.value),
  'show-all': () => model.showAllServices(),
  'choose-theme': (el) => model.setTheme(el.dataset.value),
  'open-mode': (el) => model.setOpenMode(el.dataset.value),
  toggle: (el) => {
    const on = el.getAttribute('aria-checked') !== 'true';
    switch (el.dataset.key) {
      case 'showClock': model.setShowClock(on); break;
      case 'showSafetyNotice': model.setShowSafetyNotice(on); break;
      case 'asksIfDriver': model.setAsksIfDriver(on); break;
      case 'simulating': setSimulation(on); break;
      default: break;
    }
  },
  'sim-off': () => setSimulation(false),
  'declare-driver': () => model.declareDriver(),
  'reset-ask': () => { ui.confirmReset = true; },
  'reset-cancel': () => { ui.confirmReset = false; },
  'reset-confirm': () => {
    ui.confirmReset = false;
    setSimulation(false);
    model.resetAllSettings();
  },
  'arrange-fav': (el) => model.toggleFavorite(el.dataset.svc),
  'arrange-hide': (el) => model.setHidden(el.dataset.svc, !model.isHidden(el.dataset.svc)),
  'arrange-reset': () => model.resetLayout(),
  'driver-yes': (el, event) => {
    const result = model.answerDriverQuestion(el.dataset.svc, true);
    if (result) window.open(result.url, '_blank', 'noopener');
    event.preventDefault();
  },
  'driver-no': (el, event) => {
    const result = model.answerDriverQuestion(el.dataset.svc, false);
    if (result) window.open(result.url, '_blank', 'noopener');
    event.preventDefault();
  },
  'prompt-dismiss': () => model.dismissDrivingPrompt(),
  'parked-cancel': () => model.cancelPendingLaunch(),
  'alert-ok': () => model.dismissAlert(),
  'menu-close': () => { ui.menu = null; },
  'menu-fav': (el) => {
    ui.menu = null;
    model.toggleFavorite(el.dataset.svc);
  },
};

function setSimulation(on) {
  ui.simulating = Boolean(on);
  model.updateDrivingState(ui.simulating ? 'driving' : 'unknown');
  scheduleRender('driving');
}

document.addEventListener('click', (event) => {
  // The finger that held the long press lifts: that click neither opens the
  // service nor closes the menu that just appeared under it.
  if (longPressed) {
    longPressed = false;
    event.preventDefault();
    return;
  }
  const tile = event.target.closest('[data-role="tile"]');
  if (tile) {
    if (tile.closest('[inert]')) {
      event.preventDefault();
      return;
    }
    followOrOpen(event, tile, model.select(tile.dataset.svc));
    return;
  }
  const opener = event.target.closest('[data-open]');
  if (opener) {
    const id = opener.dataset.svc;
    switch (opener.dataset.open) {
      case 'parked':
        followOrOpen(event, opener, model.confirmParked(id));
        break;
      case 'passenger':
        followOrOpen(event, opener, model.confirmPassenger(id));
        break;
      default:
        // A safe alternative offered on the safety sheet: close it, then the
        // same decision as any other tap.
        model.dismissDrivingPrompt();
        followOrOpen(event, opener, model.select(id));
    }
    return;
  }
  const actionElement = event.target.closest('[data-action]');
  if (!actionElement || actionElement.closest('[inert]')) return;
  const action = ACTIONS[actionElement.dataset.action];
  if (!action) return;
  action(actionElement, event);
  scheduleRender(actionElement.dataset.action === 'choose-theme' ? 'theme' : '');
});

document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape') {
    if (ui.menu) ui.menu = null;
    else if (ui.confirmReset) ui.confirmReset = false;
    else if (model.parkedConfirmation) model.cancelPendingLaunch();
    else if (model.alertNotice) model.dismissAlert();
    else if (model.drivingPrompt) model.dismissDrivingPrompt();
    else if (ui.modal) { ui.modal = null; ui.settingsPage = 'main'; }
    scheduleRender();
    return;
  }
  const handle = event.target.closest?.('[data-handle]');
  if (handle && (event.key === 'ArrowUp' || event.key === 'ArrowDown')) {
    event.preventDefault();
    const id = handle.closest('[data-svc]').dataset.svc;
    model.moveService(id, event.key === 'ArrowUp' ? -1 : 1);
    requestAnimationFrame(() => requestAnimationFrame(() => {
      document.querySelector(`.arrange-row[data-svc="${id}"] [data-handle]`)?.focus();
    }));
  }
});

// MARK: - Drag to reorder (arrange screen)

let drag = null;

document.addEventListener('pointerdown', (event) => {
  const handle = event.target.closest('[data-handle]');
  if (!handle) return;
  const row = handle.closest('.arrange-row');
  const list = row.parentElement;
  const rows = [...list.children];
  event.preventDefault();
  handle.setPointerCapture(event.pointerId);
  drag = {
    id: row.dataset.svc, row, rows, list,
    from: rows.indexOf(row), startY: event.clientY,
    height: row.getBoundingClientRect().height,
    target: rows.indexOf(row),
  };
  row.classList.add('is-dragging');
  list.classList.add('is-sorting');
});

document.addEventListener('pointermove', (event) => {
  if (!drag) return;
  const dy = event.clientY - drag.startY;
  const maxUp = -drag.from * drag.height;
  const maxDown = (drag.rows.length - 1 - drag.from) * drag.height;
  const clamped = Math.min(Math.max(dy, maxUp), maxDown);
  drag.row.style.transform = `translateY(${clamped}px)`;
  drag.target = Math.min(Math.max(Math.round(drag.from + clamped / drag.height), 0), drag.rows.length - 1);
  drag.rows.forEach((other, index) => {
    if (other === drag.row) return;
    let shift = 0;
    if (drag.target > drag.from && index > drag.from && index <= drag.target) shift = -drag.height;
    if (drag.target < drag.from && index < drag.from && index >= drag.target) shift = drag.height;
    other.style.transform = shift ? `translateY(${shift}px)` : '';
  });
});

function endDrag() {
  if (!drag) return;
  const { id, from, target, rows, list } = drag;
  rows.forEach((row) => { row.style.transform = ''; row.classList.remove('is-dragging'); });
  list.classList.remove('is-sorting');
  drag = null;
  if (target !== from) model.moveService(id, target - from);
}

document.addEventListener('pointerup', endDrag);
document.addEventListener('pointercancel', endDrag);

// MARK: - Clock

let lastMinute = -1;

function tick() {
  const now = new Date();
  const minute = now.getHours() * 60 + now.getMinutes();
  if (minute === lastMinute) return;
  lastMinute = minute;
  for (const el of document.querySelectorAll('[data-clock]')) el.textContent = formatTime(now);
  for (const el of document.querySelectorAll('[data-date]')) el.textContent = formatDate(now);
  for (const el of document.querySelectorAll('[data-gauge]')) {
    el.innerHTML = gaugeDial(Number(el.dataset.diameter), gaugeProgress(), el.dataset.moving === 'true');
  }
}

setInterval(tick, 5000);
document.addEventListener('visibilitychange', () => { if (!document.hidden) tick(); });
window.addEventListener('resize', () => { sizePreviews(); if (ui.menu) { ui.menu = null; scheduleRender(); } });

// MARK: - Start

appRoot.classList.add('is-entering');
renderAll();
tick();
setTimeout(() => appRoot.classList.remove('is-entering'), 1100);

if ('serviceWorker' in navigator && location.protocol === 'https:') {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('./sw.js').catch(() => {
      // Offline support is optional; the site works without it.
    });
  });
}

// For checks in the browser console and the tests page only.
window.__nivCarMedia = { model, ui, SERVICES };
