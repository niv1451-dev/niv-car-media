// Tests for webapp/js/core.js. They mirror the Swift tests of
// Packages/NivCarMediaCore: the same rules must give the same answers.
// Run in a browser (tests/index.html) or in Node (tests/run-node.mjs).

import {
  SERVICES, SERVICE_IDS, serviceById, safetyDecision, launchURL, defaultPreferences,
  decodePreferences, reconcile, moving, PreferencesStore, MemoryStorage, HomeModel,
  STORAGE_KEY, BACKUP_SUFFIX, PASSENGER_VIDEO_WHILE_DRIVING,
} from '../js/core.js';

class AssertionError extends Error {}

function eq(actual, expected, message = '') {
  const a = JSON.stringify(actual);
  const b = JSON.stringify(expected);
  if (a !== b) throw new AssertionError(`${message}\n  expected: ${b}\n  actual:   ${a}`);
}

function ok(value, message = '') {
  if (!value) throw new AssertionError(message || 'expected a true value');
}

const svc = (id) => serviceById(id);

function freshModel(entries = {}) {
  const storage = new MemoryStorage(entries);
  const model = new HomeModel(new PreferencesStore(storage));
  return { model, storage };
}

function saved(storage) {
  return JSON.parse(storage.getItem(STORAGE_KEY));
}

export const TESTS = [
  // MARK: Catalog
  ['the catalog has exactly the six services, in order', () => {
    eq(SERVICE_IDS, ['youtube', 'waze', 'maps', 'tiktok', 'netflix', 'channel13']);
  }],
  ['navigation is allowed while driving; everything else is parked only', () => {
    eq(SERVICES.filter((s) => s.usage === 'allowedWhileDriving').map((s) => s.id), ['waze', 'maps']);
    eq(SERVICES.filter((s) => s.usage === 'parkedOnly').map((s) => s.id), ['youtube', 'tiktok', 'netflix', 'channel13']);
  }],
  ['every service link is https', () => {
    for (const s of SERVICES) {
      ok(s.webURL.startsWith('https://'), `${s.id} webURL`);
      ok(s.appURL.startsWith('https://'), `${s.id} appURL`);
      ok(s.appStoreURL.startsWith('https://apps.apple.com/'), `${s.id} App Store`);
    }
  }],

  // MARK: Safety policy
  ['navigation always proceeds', () => {
    for (const state of ['unknown', 'parked', 'driving']) {
      eq(safetyDecision(svc('waze'), state, 'driver', true), 'proceed', state);
      eq(safetyDecision(svc('maps'), state, 'unanswered', false), 'proceed', state);
    }
  }],
  ['unknown is not parked: video asks for a parked confirmation', () => {
    eq(safetyDecision(svc('youtube'), 'unknown'), 'confirmParked');
    eq(safetyDecision(svc('netflix'), 'unknown', 'passenger', true), 'confirmParked');
  }],
  ['parked: video proceeds', () => {
    eq(safetyDecision(svc('tiktok'), 'parked'), 'proceed');
  }],
  ['driving with the question off: always blocked', () => {
    eq(safetyDecision(svc('youtube'), 'driving', 'unanswered', false), 'blockedWhileDriving');
    eq(safetyDecision(svc('youtube'), 'driving', 'passenger', false), 'blockedWhileDriving');
  }],
  ['driving with the question on: ask, driver blocked, passenger proceeds', () => {
    eq(safetyDecision(svc('youtube'), 'driving', 'unanswered', true), 'askIfDriver');
    eq(safetyDecision(svc('youtube'), 'driving', 'driver', true), 'blockedWhileDriving');
    eq(safetyDecision(svc('youtube'), 'driving', 'passenger', true), PASSENGER_VIDEO_WHILE_DRIVING ? 'proceed' : 'blockedWhileDriving');
    eq(safetyDecision(svc('youtube'), 'driving', 'passenger', true, false), 'blockedWhileDriving');
  }],

  // MARK: Opening
  ['open modes: app link or website; Netflix always the app link', () => {
    eq(launchURL(svc('youtube'), 'preferApp'), 'https://www.youtube.com/');
    eq(launchURL(svc('youtube'), 'systemBrowser'), 'https://m.youtube.com/');
    eq(launchURL(svc('waze'), 'preferApp'), 'https://waze.com/ul');
    eq(launchURL(svc('netflix'), 'systemBrowser'), 'https://www.netflix.com/');
    eq(launchURL(svc('maps'), 'preferApp'), 'https://www.google.com/maps/@?api=1&map_action=map');
  }],

  // MARK: Preferences
  ['defaults match the app', () => {
    const d = defaultPreferences();
    eq([d.schemaVersion, d.order, d.favorites, d.hidden, d.filter, d.openMode, d.showClock, d.showSafetyNotice, d.hapticsEnabled, d.theme, d.asksIfDriver],
      [1, SERVICE_IDS, [], [], 'all', 'preferApp', true, true, true, 'noir', true]);
  }],
  ['lenient decoding: missing keys, unknown ids and values fall back', () => {
    const p = decodePreferences({ order: ['netflix', 'ghost', 'waze', 'netflix'], favorites: ['ghost', 'waze'], theme: 'neon', openMode: 'inAppBrowser', showClock: 'yes' });
    eq(p.order, ['netflix', 'waze', 'youtube', 'maps', 'tiktok', 'channel13']);
    eq(p.favorites, ['waze']);
    eq(p.theme, 'noir');
    eq(p.openMode, 'systemBrowser');
    eq(p.showClock, true);
    eq(p.asksIfDriver, true);
  }],
  ['decoding a non-object gives null', () => {
    eq(decodePreferences(null), null);
    eq(decodePreferences([1, 2]), null);
    eq(decodePreferences('text'), null);
  }],
  ['reconcile keeps favorites and hidden in display order', () => {
    const p = reconcile({ ...defaultPreferences(), order: ['tiktok', 'youtube'], favorites: ['youtube', 'tiktok'], hidden: ['channel13', 'tiktok'] });
    eq(p.order, ['tiktok', 'youtube', 'waze', 'maps', 'netflix', 'channel13']);
    eq(p.favorites, ['tiktok', 'youtube']);
    eq(p.hidden, ['tiktok', 'channel13']);
  }],
  ['moving follows SwiftUI move(fromOffsets:toOffset:)', () => {
    const list = ['a', 'b', 'c', 'd'];
    eq(moving(list, 0, 2), ['b', 'a', 'c', 'd']);
    eq(moving(list, 0, 4), ['b', 'c', 'd', 'a']);
    eq(moving(list, 3, 0), ['d', 'a', 'b', 'c']);
    eq(moving(list, 1, 1), list);
    eq(moving(list, 2, 3), list);
  }],

  // MARK: Storage
  ['preferences survive a reload', () => {
    const { model, storage } = freshModel();
    model.toggleFavorite('netflix');
    model.setTheme('corsa');
    model.setHidden('tiktok', true);
    model.moveService('channel13', -5);
    model.setOpenMode('systemBrowser');
    model.setShowClock(false);
    model.setAsksIfDriver(false);
    const again = new HomeModel(new PreferencesStore(storage));
    eq(again.prefs, model.prefs);
    eq(again.prefs.order[0], 'channel13');
    eq(saved(storage).schemaVersion, 1);
  }],
  ['unreadable data is backed up and defaults apply', () => {
    const { model, storage } = freshModel({ [STORAGE_KEY]: '{not json' });
    eq(model.prefs, defaultPreferences());
    eq(storage.getItem(STORAGE_KEY + BACKUP_SUFFIX), '{not json');
  }],
  ['the old website\'s favorites and order are imported once', () => {
    const { model } = freshModel({
      'niv-favorites': JSON.stringify(['tiktok', 'waze']),
      'niv-order': JSON.stringify(['maps', 'waze', 'youtube', 'tiktok', 'netflix', 'channel13']),
      'niv-settings': JSON.stringify({ showClock: false, showNotice: false }),
    });
    eq(model.prefs.order, ['maps', 'waze', 'youtube', 'tiktok', 'netflix', 'channel13']);
    eq(model.prefs.favorites, ['waze', 'tiktok']);
    eq([model.prefs.showClock, model.prefs.showSafetyNotice], [false, false]);
  }],
  ['a refused save shows a notice and keeps the change for this visit', () => {
    const { model, storage } = freshModel();
    storage.failWrites = true;
    model.toggleFavorite('youtube');
    eq(model.isFavorite('youtube'), true);
    eq(model.alertNotice?.kind, 'saveFailed');
    model.dismissAlert();
    eq(model.alertNotice, null);
  }],

  // MARK: Home state
  ['favorites filter and the empty reasons', () => {
    const { model } = freshModel();
    model.setFilter('favorites');
    eq(model.emptyReason, 'noFavorites');
    model.toggleFavorite('netflix');
    eq(model.visibleServices.map((s) => s.id), ['netflix']);
    model.setHidden('netflix', true);
    eq(model.emptyReason, 'favoritesHidden');
    model.showAllServices();
    for (const id of SERVICE_IDS) model.setHidden(id, true);
    eq(model.emptyReason, 'allHidden');
  }],
  ['reset layout restores order and visibility, keeps favorites', () => {
    const { model } = freshModel();
    model.toggleFavorite('maps');
    model.moveServices(0, 6);
    model.setHidden('waze', true);
    model.resetLayout();
    eq(model.prefs.order, SERVICE_IDS);
    eq(model.prefs.hidden, []);
    eq(model.prefs.favorites, ['maps']);
  }],
  ['reset all settings returns every default', () => {
    const { model, storage } = freshModel();
    model.toggleFavorite('maps');
    model.setTheme('pure');
    model.setAsksIfDriver(false);
    model.resetAllSettings();
    eq(model.prefs, defaultPreferences());
    eq(saved(storage), defaultPreferences());
  }],
  ['navigation and watch groups split the visible services', () => {
    const { model } = freshModel();
    eq(model.navigationServices.map((s) => s.id), ['waze', 'maps']);
    eq(model.watchServices.map((s) => s.id), ['youtube', 'tiktok', 'netflix', 'channel13']);
  }],

  // MARK: Flows
  ['unknown state: video waits for the parked confirmation, then opens', () => {
    const { model } = freshModel();
    eq(model.select('youtube'), null);
    eq(model.parkedConfirmation?.id, 'youtube');
    eq(model.confirmParked('youtube')?.url, 'https://www.youtube.com/');
    eq(model.parkedConfirmation, null);
  }],
  ['cancelling the parked confirmation opens nothing', () => {
    const { model } = freshModel();
    model.select('tiktok');
    model.cancelPendingLaunch();
    eq(model.parkedConfirmation, null);
    eq(model.drivingPrompt, null);
  }],
  ['navigation opens at once in every state', () => {
    const { model } = freshModel();
    eq(model.select('waze')?.url, 'https://waze.com/ul');
    model.updateDrivingState('driving');
    eq(model.select('maps')?.service.id, 'maps');
  }],
  ['a drive that starts during the parked confirmation blocks it', () => {
    const { model } = freshModel();
    model.select('netflix');
    model.updateDrivingState('driving');
    eq(model.parkedConfirmation, null);
    eq(model.drivingPrompt?.kind, 'blocked');
    eq(model.drivingPrompt?.notice.title, 'וידאו חסום בזמן נסיעה');
    eq(model.confirmParked('netflix'), null);
  }],
  ['driving: "I am the driver" blocks video for the rest of the drive', () => {
    const { model } = freshModel();
    model.updateDrivingState('driving');
    eq(model.select('youtube'), null);
    eq(model.drivingPrompt?.kind, 'askIfDriver');
    eq(model.answerDriverQuestion('youtube', true), null);
    eq(model.drivingPrompt?.kind, 'blocked');
    model.dismissDrivingPrompt();
    eq(model.select('tiktok'), null);
    eq(model.drivingPrompt?.kind, 'blocked', 'no second question in the same drive');
    eq(model.isLocked(svc('tiktok')), true);
  }],
  ['driving: passenger confirmation opens every service until the drive ends', () => {
    const { model } = freshModel();
    model.updateDrivingState('driving');
    model.select('netflix');
    eq(model.answerDriverQuestion('netflix', false), null);
    eq(model.drivingPrompt?.kind, 'confirmPassenger');
    eq(model.confirmPassenger('netflix')?.service.id, 'netflix');
    eq(model.isPassengerMode, true);
    eq(model.status, 'passenger');
    eq(model.select('youtube')?.service.id, 'youtube', 'no further questions');
    eq(model.isLocked(svc('youtube')), false);
    model.updateDrivingState('unknown');
    eq(model.isPassengerMode, false);
    eq(model.occupant, 'unanswered');
    eq(model.select('youtube'), null);
    eq(model.parkedConfirmation?.id, 'youtube');
  }],
  ['"I am the driver" ends passenger mode at once', () => {
    const { model } = freshModel();
    model.updateDrivingState('driving');
    model.select('youtube');
    model.answerDriverQuestion('youtube', false);
    model.confirmPassenger('youtube');
    model.declareDriver();
    eq(model.isPassengerMode, false);
    eq(model.select('youtube'), null);
    eq(model.drivingPrompt?.kind, 'blocked');
  }],
  ['cancelling the driver question opens nothing and asks again next time', () => {
    const { model } = freshModel();
    model.updateDrivingState('driving');
    model.select('youtube');
    model.cancelDriverQuestion();
    eq(model.drivingPrompt, null);
    model.select('youtube');
    eq(model.drivingPrompt?.kind, 'askIfDriver');
    model.answerDriverQuestion('youtube', false);
    model.dismissDrivingPrompt();
    eq(model.occupant, 'unanswered', 'cancelling the passenger confirmation is not an answer');
  }],
  ['turning the question off ends passenger mode: everyone is the driver', () => {
    const { model } = freshModel();
    model.updateDrivingState('driving');
    model.select('youtube');
    model.answerDriverQuestion('youtube', false);
    model.confirmPassenger('youtube');
    model.setAsksIfDriver(false);
    eq(model.isPassengerMode, false);
    eq(model.select('youtube'), null);
    eq(model.drivingPrompt?.kind, 'blocked');
  }],
  ['the passenger answer is never saved', () => {
    const { model, storage } = freshModel();
    model.updateDrivingState('driving');
    model.select('youtube');
    model.answerDriverQuestion('youtube', false);
    model.confirmPassenger('youtube');
    model.toggleFavorite('waze');
    const text = storage.getItem(STORAGE_KEY);
    ok(!/passenger|occupant|driving/i.test(text), text);
    const again = new HomeModel(new PreferencesStore(storage));
    eq([again.drivingState, again.occupant], ['unknown', 'unanswered']);
  }],
  ['safe alternatives skip hidden navigation services', () => {
    const { model } = freshModel();
    model.setHidden('waze', true);
    eq(model.navigationAlternatives.map((s) => s.id), ['maps']);
  }],
];

/** Runs every test; returns { passed, failed: [{ name, message }] }. */
export function runAll() {
  const failed = [];
  let passed = 0;
  for (const [name, run] of TESTS) {
    try {
      run();
      passed += 1;
    } catch (error) {
      failed.push({ name, message: error instanceof AssertionError ? error.message : String(error?.stack || error) });
    }
  }
  return { passed, failed, total: TESTS.length };
}
