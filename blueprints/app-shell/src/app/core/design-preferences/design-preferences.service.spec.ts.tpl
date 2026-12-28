import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { ComponentDefaultsService } from '@core/component-defaults/component-defaults';
import { ThemeService } from '@core/theme/theme.service';
import {
  DESIGN_CHANGE_NOTIFIER,
  type DesignChange,
  type DesignChangeNotifier,
} from './design-change-notifier';
import {
  DEFAULT_DESIGN_PREFERENCES,
  DESIGN_SCOPES,
  DesignPreferencesService,
  LOAD_TIMEOUT_MS,
  type DesignPreferences,
} from './design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from './design-preferences.store';
import { DEFAULT_LAYOUT_MODE, ENABLED_LAYOUT_MODES, layoutTraits } from './layout-modes';

class ThemeServiceMock {
  readonly setMode = vi.fn();
  readonly applyColor = vi.fn();
  readonly applySurface = vi.fn();
}

/** A store the tests control: what it loads, what it saves and when a save finishes. */
class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  failLoad = false;
  failSave = false;
  held: (() => void) | null = null;
  holdSaves = false;
  readonly saves: DesignPreferences[] = [];
  private version = 0;

  load = vi.fn(async (): Promise<DesignPreferencesDocument | null> => {
    if (this.failLoad) throw new Error('offline');
    return this.document;
  });

  save = vi.fn(async (preferences: DesignPreferences): Promise<DesignPreferencesDocument> => {
    if (this.failSave) throw new Error('offline');
    this.saves.push(preferences);
    const document = { version: `v${++this.version}`, preferences };
    if (this.holdSaves) await new Promise<void>((resolve) => (this.held = resolve));
    this.document = document;
    return document;
  });
}

class FakeNotifier implements DesignChangeNotifier {
  listener: ((change: DesignChange) => void) | null = null;
  connect = vi.fn((listener: (change: DesignChange) => void) => (this.listener = listener));
  disconnect = vi.fn();
  emit(version: string): void {
    this.listener?.({ version });
  }
}

describe('DesignPreferencesService', () => {
  let service: DesignPreferencesService;
  let theme: ThemeServiceMock;
  let store: FakeStore;
  let notifier: FakeNotifier;

  const create = (): void => {
    TestBed.resetTestingModule();
    theme = new ThemeServiceMock();
    store = new FakeStore();
    notifier = new FakeNotifier();
    TestBed.configureTestingModule({
      providers: [
        { provide: ThemeService, useValue: theme },
        { provide: DESIGN_PREFERENCES_STORE, useValue: store },
        { provide: DESIGN_CHANGE_NOTIFIER, useValue: notifier },
      ],
    });
    service = TestBed.inject(DesignPreferencesService);
  };

  const start = async (document: DesignPreferencesDocument | null = null): Promise<void> => {
    create();
    store.document = document;
    await service.initialize();
  };

  beforeEach(() => {
    document.documentElement.removeAttribute('style');
    document.documentElement.removeAttribute('data-animations');
    document.documentElement.removeAttribute('data-layout');
    document.documentElement.removeAttribute('data-layout-traits');
  });

  it('starts with the defaults and no pending changes', async () => {
    await start();
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
    expect(service.hasChanges()).toBe(false);
    expect(service.updateAvailable()).toBe(false);
  });

  it('applies a change in real time to the variables of the document', async () => {
    await start();
    service.set('radius', 'sharp');
    service.set('density', 'compact');
    service.set('fontSize', 'large');
    service.set('buttonSize', 'small');
    const style = document.documentElement.style;
    expect(style.getPropertyValue('--sa-ui-radius-scale')).toBe('0.25');
    expect(style.getPropertyValue('--sa-ui-density-scale')).toBe('0.875');
    expect(style.getPropertyValue('--sa-ui-font-scale')).toBe('1.125');
    expect(style.getPropertyValue('--sa-ui-button-scale')).toBe('0.9');
    expect(service.hasChanges()).toBe(true);
  });

  it('turns the animations off and on through an attribute of the document', async () => {
    await start();
    service.set('animations', false);
    expect(document.documentElement.getAttribute('data-animations')).toBe('off');
    service.set('animations', true);
    expect(document.documentElement.getAttribute('data-animations')).toBe('on');
  });

  it('keeps a change only in memory until it is saved, and saves it through the store', async () => {
    await start();
    service.set('radius', 'rounded');
    expect(store.save).not.toHaveBeenCalled();
    await service.save();
    expect(store.saves[0].radius).toBe('rounded');
    expect(service.hasChanges()).toBe(false);
  });

  it('tells whether a save reached the store, so the page can say it', async () => {
    await start();
    expect(await service.save()).toBe(true);
    store.failSave = true;
    expect(await service.save()).toBe(false);
  });

  it('never touches the storage of the browser', async () => {
    const setItem = vi.spyOn(Storage.prototype, 'setItem');
    const getItem = vi.spyOn(Storage.prototype, 'getItem');
    await start();
    service.set('radius', 'rounded');
    await service.save();
    for (const spy of [setItem, getItem]) {
      expect(spy.mock.calls.filter(([key]) => String(key).includes('design-preferences'))).toEqual(
        [],
      );
      spy.mockRestore();
    }
  });

  it('brings back what the store has when the application starts', async () => {
    await start({
      version: 'v7',
      preferences: { ...DEFAULT_DESIGN_PREFERENCES, density: 'wide', showBreadcrumb: false },
    });
    expect(service.preferences().density).toBe('wide');
    expect(service.preferences().showBreadcrumb).toBe(false);
    expect(service.hasChanges()).toBe(false);
    expect(document.documentElement.style.getPropertyValue('--sa-ui-density-scale')).toBe('1.125');
  });

  it('ignores a document that is not valid', async () => {
    await start({
      version: 'v1',
      preferences: { radius: 'huge', animations: 'yes', layout: 'not-a-layout' },
    });
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
    await start({ version: 'v1', preferences: 'not an object' });
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
  });

  it('ignores the keys of Object.prototype as values', async () => {
    await start({
      version: 'v1',
      preferences: { radius: 'constructor', density: 'toString', layout: 'hasOwnProperty' },
    });
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
  });

  it('starts with the defaults when the store cannot be reached', async () => {
    create();
    store.failLoad = true;
    await service.initialize();
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
  });

  it('does not hold the application for a store that never answers', async () => {
    vi.useFakeTimers();
    try {
      create();
      store.load.mockImplementation(
        () => new Promise<DesignPreferencesDocument | null>(() => undefined),
      );
      const starting = service.initialize();
      await vi.advanceTimersByTimeAsync(LOAD_TIMEOUT_MS);
      await starting;
      expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
    } finally {
      vi.useRealTimers();
    }
  });

  describe('layout', () => {
    it('starts in the default mode, with its traits on the document', async () => {
      await start();
      expect(service.preferences().layout).toBe(DEFAULT_LAYOUT_MODE);
      expect(service.layoutTraits()).toEqual(layoutTraits(DEFAULT_LAYOUT_MODE));
      expect(document.documentElement.getAttribute('data-layout')).toBe(DEFAULT_LAYOUT_MODE);
      expect(document.documentElement.getAttribute('data-layout-traits')).toBe('floating');
    });

    it('brings back every enabled mode from the store', async () => {
      for (const layout of ENABLED_LAYOUT_MODES) {
        await start({ version: 'v1', preferences: { ...DEFAULT_DESIGN_PREFERENCES, layout } });
        expect(service.preferences().layout).toBe(layout);
        expect(document.documentElement.getAttribute('data-layout')).toBe(layout);
      }
    });

    it('switches the traits and the document when the mode changes, with no reload', async () => {
      await start();
      for (const layout of ENABLED_LAYOUT_MODES) {
        service.set('layout', layout);
        expect(service.layoutTraits()).toEqual(layoutTraits(layout));
        const traits = Object.entries(layoutTraits(layout))
          .filter(([, on]) => on)
          .map(([name]) => name)
          .join(' ');
        expect(document.documentElement.getAttribute('data-layout')).toBe(layout);
        expect(document.documentElement.getAttribute('data-layout-traits')).toBe(traits);
      }
    });
  });

  describe('component defaults', () => {
    const defaults = { button: { size: 'small', severity: 'danger' }, input: { variant: 'in' } };

    it('start empty: every component keeps its own', async () => {
      await start();
      expect(DEFAULT_DESIGN_PREFERENCES.componentDefaults).toEqual({});
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual({});
    });

    it('are applied to the components at once, with no save', async () => {
      await start();
      service.set('componentDefaults', defaults);
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual(defaults);
      expect(service.hasChanges()).toBe(true);
      expect(store.save).not.toHaveBeenCalled();
    });

    it('keep only the valid ones when they are set from the page', async () => {
      await start();
      service.set('componentDefaults', {
        button: { size: 'gigantic', severity: 'danger' },
        ghost: { size: 'small' },
      });
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual({
        button: { severity: 'danger' },
      });
      expect(service.preferences().componentDefaults).toEqual({ button: { severity: 'danger' } });
    });

    it('are saved with the rest of the preferences, in the same document', async () => {
      await start();
      service.set('componentDefaults', defaults);
      await service.save();
      expect(store.saves[0].componentDefaults).toEqual(defaults);
      expect(service.hasChanges()).toBe(false);
    });

    it('count as a change only when their value differs from the saved one, not their reference', async () => {
      await start({
        version: 'v1',
        preferences: { ...DEFAULT_DESIGN_PREFERENCES, componentDefaults: defaults },
      });
      service.set('componentDefaults', {
        input: { variant: 'in' },
        button: { severity: 'danger', size: 'small' },
      });
      expect(service.hasChanges()).toBe(false);
      service.set('componentDefaults', { ...defaults, button: { size: 'large' } });
      expect(service.hasChanges()).toBe(true);
    });

    it('are brought back from the store when the application starts', async () => {
      await start({
        version: 'v7',
        preferences: { ...DEFAULT_DESIGN_PREFERENCES, componentDefaults: defaults },
      });
      expect(service.preferences().componentDefaults).toEqual(defaults);
      expect(service.hasChanges()).toBe(false);
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual(defaults);
    });

    it('are empty in a document that was saved before they existed', async () => {
      await start({ version: 'v1', preferences: { radius: 'sharp' } });
      expect(service.preferences().componentDefaults).toEqual({});
    });

    it('drop what a document that is not valid says about them', async () => {
      await start({
        version: 'v1',
        preferences: {
          componentDefaults: {
            button: { size: 'gigantic', severity: 'danger' },
            constructor: { size: 'small' },
            input: 'in',
          },
        },
      });
      expect(service.preferences().componentDefaults).toEqual({ button: { severity: 'danger' } });
      await start({ version: 'v1', preferences: { componentDefaults: 'button' } });
      expect(service.preferences().componentDefaults).toEqual({});
      await start({ version: 'v1', preferences: { componentDefaults: ['button'] } });
      expect(service.preferences().componentDefaults).toEqual({});
    });

    it('go back to the component when the preferences are reset', async () => {
      await start();
      service.set('componentDefaults', defaults);
      await service.save();
      await service.reset();
      expect(service.preferences().componentDefaults).toEqual({});
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual({});
      expect(store.saves.at(-1)?.componentDefaults).toEqual({});
    });
  });

  describe('parts of the document kept by other services', () => {
    /** A part like the sections of the store: a value of its own under one key of the document. */
    const part = (key = 'storeDesign') => {
      const value = signal<unknown>({ sections: [] });
      const saved = signal<unknown>({ sections: [] });
      return {
        key,
        load: vi.fn((stored: unknown) => {
          value.set(stored ?? { sections: [] });
          saved.set(stored ?? { sections: [] });
        }),
        value: () => value(),
        hasChanges: () => JSON.stringify(value()) !== JSON.stringify(saved()),
        markSaved: vi.fn(() => saved.set(value())),
        reset: vi.fn(() => value.set({ sections: [] })),
        change: (next: unknown) => value.set(next),
      };
    };

    it('keeps the keys of the document it does not know when it saves', async () => {
      await start({
        version: 'v0',
        preferences: { radius: 'soft', storeDesign: { sections: ['a'] } },
      });
      service.set('radius', 'sharp');
      await service.save();
      expect(store.saves[0]).toMatchObject({ radius: 'sharp', storeDesign: { sections: ['a'] } });
    });

    it('hands a part its key of the document when it registers, before or after the load', async () => {
      await start({ version: 'v0', preferences: { storeDesign: { sections: ['a'] } } });
      const late = part();
      service.register(late);
      expect(late.load).toHaveBeenCalledWith({ sections: ['a'] });
    });

    it('counts the changes of a part, saves its value and marks it saved', async () => {
      await start();
      const sections = part();
      service.register(sections);
      expect(service.hasChanges()).toBe(false);
      sections.change({ sections: ['b'] });
      expect(service.hasChanges()).toBe(true);
      await service.save();
      expect(store.saves[0]).toMatchObject({ storeDesign: { sections: ['b'] } });
      expect(sections.markSaved).toHaveBeenCalled();
      expect(service.hasChanges()).toBe(false);
    });

    it('resets a part only from its own scope, and the reset of another one saves nothing of it', async () => {
      await start();
      const sections = { ...part(), scope: 'store-appearance' };
      service.register(sections);
      sections.change({ sections: ['b'] });
      await service.reset('ui');
      expect(sections.reset).not.toHaveBeenCalled();
      expect(store.saves.at(-1)).not.toHaveProperty('storeDesign');
      expect(service.hasChanges()).toBe(true);

      await service.reset('store-appearance');
      expect(sections.reset).toHaveBeenCalled();
      expect(store.saves.at(-1)).toMatchObject({ storeDesign: { sections: [] } });
      expect(service.hasChanges()).toBe(false);
    });

    it('resets every part with the rest of the preferences', async () => {
      await start();
      const sections = part();
      service.register(sections);
      await service.reset();
      expect(sections.reset).toHaveBeenCalled();
    });
  });

  describe('save and reset', () => {
    it('lets the store decide who saves', async () => {
      await start();
      expect(service.canSave()).toBe(true);
      store.canSave.set(false);
      expect(service.canSave()).toBe(false);
    });

    it('does not save when the store does not allow it', async () => {
      await start();
      store.canSave.set(false);
      service.set('radius', 'sharp');
      await service.save();
      expect(store.save).not.toHaveBeenCalled();
      expect(service.hasChanges()).toBe(true);
    });

    it('keeps the changes and says why when the store fails to save', async () => {
      await start();
      store.save.mockRejectedValueOnce(new Error('403'));
      service.set('radius', 'sharp');
      await service.save();
      expect(service.hasChanges()).toBe(true);
      expect(service.saveFailed()).toBe(true);
      await service.save();
      expect(service.saveFailed()).toBe(false);
    });

    it('resets to the defaults, saves them when allowed and restores the theme', async () => {
      await start();
      service.set('radius', 'sharp');
      await service.save();
      await service.reset();
      expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
      expect(store.saves.at(-1)).toEqual(DEFAULT_DESIGN_PREFERENCES);
      expect(service.hasChanges()).toBe(false);
      expect(theme.setMode).toHaveBeenCalledWith('light');
      expect(theme.applyColor).toHaveBeenCalled();
      expect(theme.applySurface).toHaveBeenCalled();
      expect(document.documentElement.style.getPropertyValue('--sa-ui-radius-scale')).toBe('1');
    });

    it('resets only what its scope covers, saves only that and leaves the rest of the changes on screen', async () => {
      await start();
      service.set('radius', 'sharp');
      service.set('animations', false);
      await service.save();
      service.set('density', 'compact');
      service.set('showBreadcrumb', false);

      await service.reset('other');
      expect(service.preferences()).toMatchObject({
        animations: true,
        showBreadcrumb: true,
        radius: 'sharp',
        density: 'compact',
      });
      expect(store.saves.at(-1)).toMatchObject({
        animations: true,
        showBreadcrumb: true,
        radius: 'sharp',
        density: 'normal',
      });
      expect(service.hasChanges()).toBe(true);
      expect(theme.setMode).not.toHaveBeenCalled();
      expect(theme.applyColor).not.toHaveBeenCalled();
    });

    it('waits for a save in flight, so a reset never brings back what it was saving', async () => {
      await start();
      service.set('radius', 'sharp');
      const saving = service.save();
      await service.reset('other');
      await saving;
      expect(store.saves.at(-1)).toMatchObject({ radius: 'sharp', animations: true });
      expect(service.hasChanges()).toBe(false);
    });

    it('resets the theme only from its own scope, without touching nor saving the document', async () => {
      await start();
      service.set('radius', 'sharp');
      await service.reset('theme');
      expect(theme.setMode).toHaveBeenCalledWith('light');
      expect(theme.applyColor).toHaveBeenCalled();
      expect(service.preferences().radius).toBe('sharp');
      expect(store.save).not.toHaveBeenCalled();
    });

    it('covers every preference with one scope and only one', () => {
      expect(Object.values(DESIGN_SCOPES).flat().sort()).toEqual(
        Object.keys(DEFAULT_DESIGN_PREFERENCES).sort(),
      );
    });

    it('resets only what is on screen when the store does not allow saving', async () => {
      await start();
      store.canSave.set(false);
      service.set('radius', 'sharp');
      await service.reset();
      expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
      expect(store.save).not.toHaveBeenCalled();
    });
  });

  describe('a change made by someone else', () => {
    it('connects the notifier once the document is loaded', async () => {
      await start();
      expect(notifier.connect).toHaveBeenCalledTimes(1);
    });

    it('tells the user when the platform has another version of the design', async () => {
      await start({ version: 'v1', preferences: DEFAULT_DESIGN_PREFERENCES });
      notifier.emit('v1');
      expect(service.updateAvailable()).toBe(false);
      notifier.emit('v2');
      await Promise.resolve();
      expect(service.updateAvailable()).toBe(true);
    });

    it('does not announce the own save to whoever made it', async () => {
      await start();
      service.set('radius', 'sharp');
      await service.save();
      notifier.emit('v1');
      await Promise.resolve();
      expect(service.updateAvailable()).toBe(false);
    });

    it('waits for a save that is still running before comparing versions', async () => {
      await start();
      store.holdSaves = true;
      service.set('radius', 'sharp');
      const saving = service.save();
      notifier.emit('v1');
      store.held?.();
      await saving;
      await Promise.resolve();
      expect(service.updateAvailable()).toBe(false);
    });

    it('never applies the new design by itself', async () => {
      await start({ version: 'v1', preferences: DEFAULT_DESIGN_PREFERENCES });
      service.set('radius', 'sharp');
      notifier.emit('v2');
      await Promise.resolve();
      expect(service.preferences().radius).toBe('sharp');
    });

    it('disconnects the notifier when the service is destroyed', async () => {
      await start();
      TestBed.resetTestingModule();
      expect(notifier.disconnect).toHaveBeenCalled();
    });
  });
});
