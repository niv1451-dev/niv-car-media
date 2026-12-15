// NIV CAR MEDIA, web edition: the rules of the app, without any page code.
//
// A port of Packages/NivCarMediaCore from the iOS app (version 0.2.1):
// the six services, the safety decision, the driver and passenger flow,
// favorites, order, hidden services and the stored preferences. There is no
// DOM here, so the same file runs in the browser and in Node (webapp/tests).
//
// The web edition cannot read the iPhone's motion sensors. The driving state
// therefore starts as "unknown" (exactly what the app does without a sensor)
// and only changes through the clearly labelled driving simulation.

export const APP_VERSION = '0.2.1';
export const WEB_VERSION = 'Web 0.2.1';

// MARK: - Services

/** @typedef {'allowedWhileDriving' | 'parkedOnly'} DrivingUsage */

/**
 * The six services of the app, in the app's catalog order.
 * IDs match the iOS app and the old website, so saved data can be shared.
 * appURL: an https link the service's iOS app claims (Universal Link).
 * Tapped in Safari it opens the app when installed, otherwise the website.
 */
export const SERVICES = Object.freeze([
  {
    id: 'youtube', name: 'YouTube', subtitle: 'סרטונים ומוזיקה',
    category: 'video', usage: 'parkedOnly',
    webURL: 'https://m.youtube.com/', appURL: 'https://www.youtube.com/',
    appStoreURL: 'https://apps.apple.com/app/id544007664', webUsable: true,
    brand: { background: '#E62117', foreground: '#FFFFFF', glow: '#FF2828', glyph: { symbol: 'play' } },
  },
  {
    id: 'waze', name: 'Waze', subtitle: 'ניווט ודיווחי דרך',
    category: 'navigation', usage: 'allowedWhileDriving',
    webURL: 'https://www.waze.com/live-map/', appURL: 'https://waze.com/ul',
    appStoreURL: 'https://apps.apple.com/app/id323229106', webUsable: true,
    brand: { background: '#28A9E8', foreground: '#FFFFFF', glow: '#28A9E8', glyph: { symbol: 'north' } },
  },
  {
    id: 'maps', name: 'Google Maps', subtitle: 'מפות וניווט',
    category: 'navigation', usage: 'allowedWhileDriving',
    webURL: 'https://maps.google.com/', appURL: 'https://www.google.com/maps/@?api=1&map_action=map',
    appStoreURL: 'https://apps.apple.com/app/id585027354', webUsable: true,
    brand: { background: '#EAF2FF', foreground: '#3267BA', glow: '#4E95FF', glyph: { symbol: 'pin' } },
  },
  {
    id: 'tiktok', name: 'TikTok', subtitle: 'תוכן קצר וקליפים',
    category: 'social', usage: 'parkedOnly',
    webURL: 'https://www.tiktok.com/', appURL: 'https://www.tiktok.com/',
    appStoreURL: 'https://apps.apple.com/app/id835599320', webUsable: true,
    brand: { background: '#10151D', foreground: '#FFFFFF', glow: '#20D5D2', glyph: { symbol: 'note' } },
  },
  {
    id: 'netflix', name: 'Netflix', subtitle: 'סדרות וסרטים',
    category: 'video', usage: 'parkedOnly',
    webURL: 'https://www.netflix.com/', appURL: 'https://www.netflix.com/',
    appStoreURL: 'https://apps.apple.com/app/id363590051',
    // Netflix does not play video in mobile browsers.
    webUsable: false,
    brand: { background: '#171717', foreground: '#E50914', glow: '#E50914', glyph: { text: 'N' } },
  },
  {
    id: 'channel13', name: 'ערוץ 13', subtitle: 'לוח שידורים ותוכן',
    category: 'television', usage: 'parkedOnly',
    webURL: 'https://13tv.co.il/tv-guide/', appURL: 'https://13tv.co.il/tv-guide/',
    appStoreURL: 'https://apps.apple.com/app/id322663128', webUsable: true,
    brand: { background: '#D71920', foreground: '#FFFFFF', glow: '#ED2934', glyph: { text: '13' } },
  },
].map((service) => Object.freeze(service)));

export const SERVICE_IDS = Object.freeze(SERVICES.map((service) => service.id));

export function serviceById(id) {
  return SERVICES.find((service) => service.id === id) ?? null;
}

// MARK: - Opening a service

/** How services open on the web. The iOS app has a third mode, an in-app
 * browser, which a website cannot offer: other sites refuse to be embedded. */
export const OPEN_MODES = Object.freeze(['preferApp', 'systemBrowser']);

/**
 * The address a tap opens.
 * - preferApp: the Universal Link, so iOS opens the installed app, or the site.
 * - systemBrowser: the website. A site that cannot work on an iPhone
 *   (Netflix) keeps the app link, as the iOS app does.
 */
export function launchURL(service, openMode) {
  if (openMode === 'systemBrowser' && service.webUsable) return service.webURL;
  return service.appURL ?? service.webURL;
}

// MARK: - Safety policy (SafetyPolicy.swift)

/** On by the owner's product decision of 2026-12-12 (see the iOS app):
 * "I am the passenger" opens all six services during the current drive.
 * The driver branch never reads it. */
export const PASSENGER_VIDEO_WHILE_DRIVING = true;

/**
 * The one decision taken before opening a service, identical to the app.
 * @returns {'proceed' | 'confirmParked' | 'askIfDriver' | 'blockedWhileDriving'}
 */
export function safetyDecision(service, drivingState, occupant = 'unanswered', asksIfDriver = false,
  passengerVideoEnabled = PASSENGER_VIDEO_WHILE_DRIVING) {
  if (service.usage !== 'parkedOnly') return 'proceed';
  switch (drivingState) {
    case 'driving':
      // With the question off the user is always treated as the driver.
      if (asksIfDriver !== true) return 'blockedWhileDriving';
      if (occupant === 'driver') return 'blockedWhileDriving';
      if (occupant === 'passenger') return passengerVideoEnabled ? 'proceed' : 'blockedWhileDriving';
      return 'askIfDriver';
    case 'parked':
      return 'proceed';
    default:
      // Unknown is not proof that the vehicle is parked: always ask.
      return 'confirmParked';
  }
}

// MARK: - Preferences (UserPreferences.swift)

export const THEMES = Object.freeze(['noir', 'grandTouring', 'corsa', 'pure']);
export const DEFAULT_THEME = 'noir';
export const FILTERS = Object.freeze(['all', 'favorites']);
export const SCHEMA_VERSION = 1;
/** The same key name the iOS app uses in UserDefaults. */
export const STORAGE_KEY = 'niv.car.media.preferences';
export const BACKUP_SUFFIX = '.unreadable-backup';

export function defaultPreferences() {
  return {
    schemaVersion: SCHEMA_VERSION,
    order: SERVICE_IDS.slice(),
    favorites: [],
    hidden: [],
    filter: 'all',
    openMode: 'preferApp',
    showClock: true,
    showSafetyNotice: true,
    hapticsEnabled: true,
    theme: DEFAULT_THEME,
    asksIfDriver: true,
  };
}

function idList(value) {
  if (!Array.isArray(value)) return [];
  return value.filter((id) => typeof id === 'string' && SERVICE_IDS.includes(id));
}

function oneOf(value, allowed, fallback) {
  return allowed.includes(value) ? value : fallback;
}

function bool(value, fallback) {
  return typeof value === 'boolean' ? value : fallback;
}

/**
 * Lenient decoding, as in the app: missing keys take defaults, unknown IDs
 * are dropped, unknown values fall back to defaults. Returns null only when
 * the value is not an object at all (then the caller keeps a backup).
 */
export function decodePreferences(raw) {
  if (raw === null || typeof raw !== 'object' || Array.isArray(raw)) return null;
  const defaults = defaultPreferences();
  // The app's third mode (inAppBrowser) has no web equivalent: use the browser.
  const openMode = raw.openMode === 'inAppBrowser' ? 'systemBrowser' : raw.openMode;
  return reconcile({
    schemaVersion: Number.isInteger(raw.schemaVersion) ? raw.schemaVersion : SCHEMA_VERSION,
    order: idList(raw.order),
    favorites: idList(raw.favorites),
    hidden: idList(raw.hidden),
    filter: oneOf(raw.filter, FILTERS, defaults.filter),
    openMode: oneOf(openMode, OPEN_MODES, defaults.openMode),
    showClock: bool(raw.showClock, defaults.showClock),
    showSafetyNotice: bool(raw.showSafetyNotice, defaults.showSafetyNotice),
    hapticsEnabled: bool(raw.hapticsEnabled, defaults.hapticsEnabled),
    theme: oneOf(raw.theme, THEMES, DEFAULT_THEME),
    asksIfDriver: bool(raw.asksIfDriver, defaults.asksIfDriver),
  });
}

function unique(list) {
  return list.filter((item, index) => list.indexOf(item) === index);
}

/**
 * Makes the preferences consistent with the catalog: drops duplicates and
 * unknown IDs, appends missing services in catalog order, and keeps
 * favorites and hidden as subsets in display order.
 */
export function reconcile(prefs) {
  const order = unique(idList(prefs.order));
  for (const id of SERVICE_IDS) if (!order.includes(id)) order.push(id);
  const favorites = new Set(idList(prefs.favorites));
  const hidden = new Set(idList(prefs.hidden));
  return {
    ...prefs,
    schemaVersion: SCHEMA_VERSION,
    order,
    favorites: order.filter((id) => favorites.has(id)),
    hidden: order.filter((id) => hidden.has(id)),
  };
}

/** SwiftUI's move(fromOffsets:toOffset:) for one index: destination is an
 * offset in the array before the move. */
export function moving(list, from, destination) {
  if (from < 0 || from >= list.length) return list.slice();
  const to = Math.min(Math.max(destination, 0), list.length);
  const item = list[from];
  const before = list.slice(0, to).filter((_, index) => index !== from);
  const after = list.slice(to).filter((_, index) => index + to !== from);
  return [...before, item, ...after];
}

// MARK: - Storage (PreferencesStore.swift)

/**
 * Stores preferences as JSON in a Storage-like object (localStorage).
 * Unreadable data is copied to a backup key before anything overwrites it.
 * On first use it imports favorites, order and the two display settings of
 * the old website (keys niv-favorites, niv-order, niv-settings) when present.
 */
export class PreferencesStore {
  constructor(storage, key = STORAGE_KEY) {
    this.storage = storage;
    this.key = key;
  }

  load() {
    let text = null;
    try {
      text = this.storage.getItem(this.key);
    } catch {
      return null;
    }
    if (text === null) return this.importLegacy();
    let decoded = null;
    try {
      decoded = decodePreferences(JSON.parse(text));
    } catch {
      decoded = null;
    }
    if (decoded === null) this.keepBackup(text);
    return decoded;
  }

  save(prefs) {
    // Throws when the browser refuses (for example storage is full or blocked).
    this.storage.setItem(this.key, JSON.stringify(prefs));
  }

  reset() {
    try {
      this.storage.removeItem(this.key);
    } catch {
      // Nothing stored or storage blocked: the defaults apply anyway.
    }
  }

  keepBackup(text) {
    try {
      const backupKey = this.key + BACKUP_SUFFIX;
      if (this.storage.getItem(backupKey) === null) this.storage.setItem(backupKey, text);
    } catch {
      // A backup is a courtesy; never fail loading because of it.
    }
  }

  importLegacy() {
    const read = (key) => {
      try {
        const value = this.storage.getItem(key);
        return value === null ? undefined : JSON.parse(value);
      } catch {
        return undefined;
      }
    };
    const favorites = read('niv-favorites');
    const order = read('niv-order');
    const settings = read('niv-settings');
    if (favorites === undefined && order === undefined && settings === undefined) return null;
    const legacy = settings && typeof settings === 'object' ? settings : {};
    return decodePreferences({
      order: Array.isArray(order) ? order : undefined,
      favorites: Array.isArray(favorites) ? favorites : undefined,
      showClock: legacy.showClock,
      showSafetyNotice: legacy.showNotice,
    });
  }
}

/** A store in memory, for tests. */
export class MemoryStorage {
  constructor(entries = {}) {
    this.map = new Map(Object.entries(entries));
    this.failWrites = false;
  }
  getItem(key) { return this.map.has(key) ? this.map.get(key) : null; }
  setItem(key, value) {
    if (this.failWrites) throw new Error('QuotaExceededError');
    this.map.set(key, String(value));
  }
  removeItem(key) { this.map.delete(key); }
}

// MARK: - Notices (UserNotice in HomeViewModel.swift)

// The titles are the app's. Two messages are worded for the web on purpose:
// the site cannot detect a drive, so it never says "a drive was detected".
export const NOTICES = {
  blockedWhileDriving: (service) => ({
    kind: 'blockedWhileDriving', serviceId: service.id,
    title: 'וידאו חסום בזמן נסיעה',
    message: `במצב נסיעה ${service.name} לא ייפתח. `
      + 'שירותי וידאו זמינים רק כשהרכב חונה. '
      + 'לניווט אפשר להשתמש ב-Waze או ב-Google Maps. '
      + 'באתר, מצב נסיעה הוא הדמיה בלבד: כדי לסיים אותה, הקש „סיום נסיעה” בראש המסך.',
  }),
  passengerViewingUnavailable: (service) => ({
    kind: 'passengerViewingUnavailable', serviceId: service.id,
    title: 'צפייה לנוסעים כבויה',
    message: 'סימנת שאתה נוסע, אבל בגרסה הזו צפייה בזמן נסיעה כבויה גם לנוסעים. '
      + `${service.name} ייפתח כשהרכב יחנה. `
      + 'לניווט אפשר להשתמש ב-Waze או ב-Google Maps.',
  }),
  saveFailed: () => ({
    kind: 'saveFailed', serviceId: null,
    title: 'ההגדרות לא נשמרו',
    message: 'השינוי יחול עד לסגירת האתר. ייתכן שהדפדפן חוסם שמירה (למשל גלישה פרטית). נסה שוב מאוחר יותר.',
  }),
};

// MARK: - Home model (HomeState.swift + HomeViewModel.swift)

/**
 * State and actions of the home, arrange and settings screens.
 * Every tap on a service goes through select(), which applies the one shared
 * safety decision. Methods that may open a service return { url, service }
 * when it may open now, or null when the user must answer something first.
 */
export class HomeModel {
  constructor(store) {
    this.store = store;
    this.prefs = reconcile(store.load() ?? defaultPreferences());
    /** @type {'unknown' | 'parked' | 'driving'} */
    this.drivingState = 'unknown';
    /** @type {'unanswered' | 'driver' | 'passenger'} Memory only, never saved. */
    this.occupant = 'unanswered';
    /** @type {null | { kind: 'confirmParked' | 'askIfDriver' | 'confirmPassenger', serviceId: string }} */
    this.pending = null;
    this.notice = null;
    this.listeners = new Set();
  }

  subscribe(listener) {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  emit(reason) {
    for (const listener of this.listeners) listener(reason);
  }

  // MARK: Queries

  get allServicesInOrder() {
    return this.prefs.order.map(serviceById).filter(Boolean);
  }

  get visibleServices() {
    return this.allServicesInOrder.filter((service) => !this.isHidden(service.id)
      && (this.prefs.filter === 'all' || this.isFavorite(service.id)));
  }

  /** @returns {null | 'noFavorites' | 'favoritesHidden' | 'allHidden'} */
  get emptyReason() {
    if (this.visibleServices.length > 0) return null;
    if (this.prefs.filter === 'favorites') {
      return this.prefs.favorites.length === 0 ? 'noFavorites' : 'favoritesHidden';
    }
    return 'allHidden';
  }

  isFavorite(id) { return this.prefs.favorites.includes(id); }
  isHidden(id) { return this.prefs.hidden.includes(id); }

  get isPassengerMode() {
    return this.drivingState === 'driving' && this.occupant === 'passenger';
  }

  /** @returns {'unknown' | 'parked' | 'driving' | 'passenger'} */
  get status() {
    return this.isPassengerMode ? 'passenger' : this.drivingState;
  }

  get navigationServices() {
    return this.visibleServices.filter((service) => service.usage === 'allowedWhileDriving');
  }

  get watchServices() {
    return this.visibleServices.filter((service) => service.usage === 'parkedOnly');
  }

  /** Video under the driver's rules while driving: drawn dimmed with a lock. */
  isLocked(service) {
    return this.status === 'driving' && service.usage === 'parkedOnly';
  }

  /** Navigation offered as the safe alternative; hidden services are not offered. */
  get navigationAlternatives() {
    return this.allServicesInOrder.filter((service) => service.usage === 'allowedWhileDriving'
      && !this.isHidden(service.id));
  }

  /** The current driving-safety step, or null. A question wins over an older notice. */
  get drivingPrompt() {
    if (this.pending?.kind === 'askIfDriver') return { kind: 'askIfDriver', service: serviceById(this.pending.serviceId) };
    if (this.pending?.kind === 'confirmPassenger') return { kind: 'confirmPassenger', service: serviceById(this.pending.serviceId) };
    if (this.notice?.serviceId) return { kind: 'blocked', notice: this.notice };
    return null;
  }

  get parkedConfirmation() {
    return this.pending?.kind === 'confirmParked' ? serviceById(this.pending.serviceId) : null;
  }

  /** A notice that is not about driving (shown as an alert). */
  get alertNotice() {
    return this.notice && !this.notice.serviceId ? this.notice : null;
  }

  // MARK: Driving

  /** Receives the driving state. Unknown never means parked. A drive that
   * starts while the parked confirmation is open cancels it; a drive that
   * ends forgets the driver/passenger answer. */
  updateDrivingState(state) {
    if (!['unknown', 'parked', 'driving'].includes(state) || state === this.drivingState) return;
    this.drivingState = state;
    if (state !== 'driving') this.clearOccupant();
    if (state === 'driving' && this.pending?.kind === 'confirmParked') {
      const service = serviceById(this.pending.serviceId);
      this.pending = null;
      this.notice = NOTICES.blockedWhileDriving(service);
    }
    this.emit('driving');
  }

  clearOccupant() {
    this.occupant = 'unanswered';
    if (this.pending?.kind === 'askIfDriver' || this.pending?.kind === 'confirmPassenger') this.pending = null;
  }

  // MARK: Launching

  /** Entry point for a tap on a service. */
  select(id) {
    const service = serviceById(id);
    if (!service) return null;
    return this.decide(service);
  }

  decide(service) {
    const decision = safetyDecision(service, this.drivingState, this.occupant, this.prefs.asksIfDriver);
    switch (decision) {
      case 'proceed':
        return { url: launchURL(service, this.prefs.openMode), service };
      case 'confirmParked':
        this.pending = { kind: 'confirmParked', serviceId: service.id };
        break;
      case 'askIfDriver':
        this.pending = { kind: 'askIfDriver', serviceId: service.id };
        break;
      default:
        this.notice = this.occupant === 'passenger'
          ? NOTICES.passengerViewingUnavailable(service)
          : NOTICES.blockedWhileDriving(service);
    }
    this.emit('prompt');
    return null;
  }

  /** "Yes" blocks video for the rest of this drive; "no" asks for confirmation. */
  answerDriverQuestion(id, isDriver) {
    const service = serviceById(id);
    if (!service) return null;
    this.pending = null;
    if (this.drivingState !== 'driving' || !this.prefs.asksIfDriver) return this.decide(service);
    if (isDriver) {
      this.occupant = 'driver';
      return this.decide(service);
    }
    this.pending = { kind: 'confirmPassenger', serviceId: service.id };
    this.emit('prompt');
    return null;
  }

  /** "I am not driving and the screen is not visible to the driver." */
  confirmPassenger(id) {
    const service = serviceById(id);
    if (!service) return null;
    this.pending = null;
    if (this.drivingState !== 'driving' || !this.prefs.asksIfDriver) return this.decide(service);
    this.occupant = 'passenger';
    const result = this.decide(service);
    this.emit('passenger');
    return result;
  }

  cancelDriverQuestion() {
    if (this.pending?.kind === 'askIfDriver' || this.pending?.kind === 'confirmPassenger') {
      this.pending = null;
      this.emit('prompt');
    }
  }

  /** "I am the driver": ends passenger mode at once; video locks again. */
  declareDriver() {
    if (this.drivingState !== 'driving') return;
    this.occupant = 'driver';
    this.emit('passenger');
  }

  /** The user confirmed the vehicle is parked. Re-checks: never while driving. */
  confirmParked(id) {
    const service = serviceById(id);
    this.pending = null;
    if (!service) return null;
    if (this.drivingState === 'driving') {
      this.notice = NOTICES.blockedWhileDriving(service);
      this.emit('prompt');
      return null;
    }
    this.emit('prompt');
    return { url: launchURL(service, this.prefs.openMode), service };
  }

  cancelPendingLaunch() {
    if (this.pending?.kind === 'confirmParked') {
      this.pending = null;
      this.emit('prompt');
    }
  }

  /** Closing the safety sheet never opens anything. */
  dismissDrivingPrompt() {
    if (this.pending?.kind === 'askIfDriver' || this.pending?.kind === 'confirmPassenger') this.pending = null;
    if (this.notice?.serviceId) this.notice = null;
    this.emit('prompt');
  }

  dismissAlert() {
    if (this.notice && !this.notice.serviceId) {
      this.notice = null;
      this.emit('prompt');
    }
  }

  // MARK: Editing

  mutate(change, reason = 'prefs') {
    const before = JSON.stringify(this.prefs);
    const next = { ...this.prefs };
    change(next);
    const reconciled = reconcile(next);
    if (JSON.stringify(reconciled) === before) return;
    this.prefs = reconciled;
    this.persist();
    this.emit(reason);
  }

  persist() {
    try {
      this.store.save(this.prefs);
    } catch {
      this.notice = NOTICES.saveFailed();
    }
  }

  toggleFavorite(id) {
    this.mutate((p) => {
      p.favorites = p.favorites.includes(id) ? p.favorites.filter((f) => f !== id) : [...p.favorites, id];
    });
  }

  setHidden(id, hidden) {
    this.mutate((p) => {
      p.hidden = p.hidden.filter((h) => h !== id);
      if (hidden) p.hidden.push(id);
    });
  }

  /** Moves one service up (negative) or down (positive). */
  moveService(id, delta) {
    this.mutate((p) => {
      const index = p.order.indexOf(id);
      if (index < 0) return;
      const target = Math.min(Math.max(index + delta, 0), p.order.length - 1);
      if (target === index) return;
      const order = p.order.slice();
      order.splice(index, 1);
      order.splice(target, 0, id);
      p.order = order;
    });
  }

  /** Same semantics as SwiftUI's onMove: destination is an offset before the move. */
  moveServices(from, destination) {
    this.mutate((p) => { p.order = moving(p.order, from, destination); });
  }

  /** Restores catalog order and shows everything. Favorites are kept. */
  resetLayout() {
    this.mutate((p) => {
      p.order = SERVICE_IDS.slice();
      p.hidden = [];
    });
  }

  setFilter(filter) {
    if (!FILTERS.includes(filter)) return;
    this.mutate((p) => { p.filter = filter; }, 'filter');
  }

  showAllServices() { this.setFilter('all'); }

  setOpenMode(mode) {
    if (!OPEN_MODES.includes(mode)) return;
    this.mutate((p) => { p.openMode = mode; });
  }

  setTheme(theme) {
    if (!THEMES.includes(theme)) return;
    this.mutate((p) => { p.theme = theme; }, 'theme');
  }

  setShowClock(value) { this.mutate((p) => { p.showClock = Boolean(value); }); }
  setShowSafetyNotice(value) { this.mutate((p) => { p.showSafetyNotice = Boolean(value); }); }

  /** Turning the question off ends passenger mode at once: everyone is the driver. */
  setAsksIfDriver(value) {
    this.mutate((p) => { p.asksIfDriver = Boolean(value); });
    if (!value) {
      this.clearOccupant();
      this.emit('passenger');
    }
  }

  /** Restores every setting to its default, including favorites and the design. */
  resetAllSettings() {
    this.store.reset();
    this.prefs = defaultPreferences();
    this.clearOccupant();
    this.persist();
    this.emit('theme');
  }
}
