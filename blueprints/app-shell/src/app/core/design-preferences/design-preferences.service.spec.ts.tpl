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

/** Un almacén que controlan las pruebas: qué carga, qué guarda y cuándo termina un guardado. */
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

  it('arranca con los valores por defecto y sin cambios pendientes', async () => {
    await start();
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
    expect(service.hasChanges()).toBe(false);
    expect(service.updateAvailable()).toBe(false);
  });

  it('aplica un cambio en tiempo real a las variables del documento', async () => {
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

  it('apaga y enciende las animaciones con un atributo del documento', async () => {
    await start();
    service.set('animations', false);
    expect(document.documentElement.getAttribute('data-animations')).toBe('off');
    service.set('animations', true);
    expect(document.documentElement.getAttribute('data-animations')).toBe('on');
  });

  it('mantiene un cambio solo en memoria hasta que se guarda, y lo guarda con el almacén', async () => {
    await start();
    service.set('radius', 'rounded');
    expect(store.save).not.toHaveBeenCalled();
    await service.save();
    expect(store.saves[0].radius).toBe('rounded');
    expect(service.hasChanges()).toBe(false);
  });

  it('dice si un guardado llegó al almacén, para que la página lo pueda decir', async () => {
    await start();
    expect(await service.save()).toBe(true);
    store.failSave = true;
    expect(await service.save()).toBe(false);
  });

  it('nunca toca el almacenamiento del navegador', async () => {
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

  it('recupera lo que tiene el almacén cuando arranca la aplicación', async () => {
    await start({
      version: 'v7',
      preferences: { ...DEFAULT_DESIGN_PREFERENCES, density: 'wide', showBreadcrumb: false },
    });
    expect(service.preferences().density).toBe('wide');
    expect(service.preferences().showBreadcrumb).toBe(false);
    expect(service.hasChanges()).toBe(false);
    expect(document.documentElement.style.getPropertyValue('--sa-ui-density-scale')).toBe('1.125');
  });

  it('ignora un documento que no es válido', async () => {
    await start({
      version: 'v1',
      preferences: { radius: 'huge', animations: 'yes', layout: 'not-a-layout' },
    });
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
    await start({ version: 'v1', preferences: 'not an object' });
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
  });

  it('ignora las claves de Object.prototype como valores', async () => {
    await start({
      version: 'v1',
      preferences: { radius: 'constructor', density: 'toString', layout: 'hasOwnProperty' },
    });
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
  });

  it('arranca con los valores por defecto cuando no se llega al almacén', async () => {
    create();
    store.failLoad = true;
    await service.initialize();
    expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
  });

  it('no retiene la aplicación por un almacén que nunca responde', async () => {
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
    it('arranca en el modo por defecto, con sus rasgos en el documento', async () => {
      await start();
      expect(service.preferences().layout).toBe(DEFAULT_LAYOUT_MODE);
      expect(service.layoutTraits()).toEqual(layoutTraits(DEFAULT_LAYOUT_MODE));
      expect(document.documentElement.getAttribute('data-layout')).toBe(DEFAULT_LAYOUT_MODE);
      expect(document.documentElement.getAttribute('data-layout-traits')).toBe('floating');
    });

    it('recupera cada modo habilitado desde el almacén', async () => {
      for (const layout of ENABLED_LAYOUT_MODES) {
        await start({ version: 'v1', preferences: { ...DEFAULT_DESIGN_PREFERENCES, layout } });
        expect(service.preferences().layout).toBe(layout);
        expect(document.documentElement.getAttribute('data-layout')).toBe(layout);
      }
    });

    it('cambia los rasgos y el documento cuando cambia el modo, sin recargar', async () => {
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

  describe('valores de los componentes', () => {
    const defaults = { button: { size: 'small', severity: 'danger' }, input: { variant: 'in' } };

    it('empiezan vacíos: cada componente conserva el suyo', async () => {
      await start();
      expect(DEFAULT_DESIGN_PREFERENCES.componentDefaults).toEqual({});
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual({});
    });

    it('se aplican a los componentes al momento, sin guardar', async () => {
      await start();
      service.set('componentDefaults', defaults);
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual(defaults);
      expect(service.hasChanges()).toBe(true);
      expect(store.save).not.toHaveBeenCalled();
    });

    it('conservan solo los válidos cuando se ponen desde la página', async () => {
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

    it('se guardan con el resto de las preferencias, en el mismo documento', async () => {
      await start();
      service.set('componentDefaults', defaults);
      await service.save();
      expect(store.saves[0].componentDefaults).toEqual(defaults);
      expect(service.hasChanges()).toBe(false);
    });

    it('cuentan como cambio solo cuando su valor difiere del guardado, no su referencia', async () => {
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

    it('se recuperan del almacén cuando arranca la aplicación', async () => {
      await start({
        version: 'v7',
        preferences: { ...DEFAULT_DESIGN_PREFERENCES, componentDefaults: defaults },
      });
      expect(service.preferences().componentDefaults).toEqual(defaults);
      expect(service.hasChanges()).toBe(false);
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual(defaults);
    });

    it('están vacíos en un documento guardado antes de que existieran', async () => {
      await start({ version: 'v1', preferences: { radius: 'sharp' } });
      expect(service.preferences().componentDefaults).toEqual({});
    });

    it('descarta lo que un documento inválido dice de ellos', async () => {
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

    it('vuelven al componente cuando se restablecen las preferencias', async () => {
      await start();
      service.set('componentDefaults', defaults);
      await service.save();
      await service.reset();
      expect(service.preferences().componentDefaults).toEqual({});
      expect(TestBed.inject(ComponentDefaultsService).defaults()).toEqual({});
      expect(store.saves.at(-1)?.componentDefaults).toEqual({});
    });
  });

  describe('partes del documento que guardan otros servicios', () => {
    /** Una parte como las secciones de la tienda: un valor propio bajo una clave del documento. */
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

    it('conserva al guardar las claves del documento que no conoce', async () => {
      await start({
        version: 'v0',
        preferences: { radius: 'soft', storeDesign: { sections: ['a'] } },
      });
      service.set('radius', 'sharp');
      await service.save();
      expect(store.saves[0]).toMatchObject({ radius: 'sharp', storeDesign: { sections: ['a'] } });
    });

    it('entrega a una parte su clave del documento cuando se registra, antes o después de la carga', async () => {
      await start({ version: 'v0', preferences: { storeDesign: { sections: ['a'] } } });
      const late = part();
      service.register(late);
      expect(late.load).toHaveBeenCalledWith({ sections: ['a'] });
    });

    it('cuenta los cambios de una parte, guarda su valor y la marca como guardada', async () => {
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

    it('restablece una parte solo desde su propio alcance, y restablecer otro no guarda nada de ella', async () => {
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

    it('restablece todas las partes con el resto de las preferencias', async () => {
      await start();
      const sections = part();
      service.register(sections);
      await service.reset();
      expect(sections.reset).toHaveBeenCalled();
    });
  });

  describe('guardar y restablecer', () => {
    it('deja que el almacén decida quién guarda', async () => {
      await start();
      expect(service.canSave()).toBe(true);
      store.canSave.set(false);
      expect(service.canSave()).toBe(false);
    });

    it('no guarda cuando el almacén no lo permite', async () => {
      await start();
      store.canSave.set(false);
      service.set('radius', 'sharp');
      await service.save();
      expect(store.save).not.toHaveBeenCalled();
      expect(service.hasChanges()).toBe(true);
    });

    it('conserva los cambios y dice por qué cuando el almacén no logra guardar', async () => {
      await start();
      store.save.mockRejectedValueOnce(new Error('403'));
      service.set('radius', 'sharp');
      await service.save();
      expect(service.hasChanges()).toBe(true);
      expect(service.saveFailed()).toBe(true);
      await service.save();
      expect(service.saveFailed()).toBe(false);
    });

    it('restablece los valores por defecto, los guarda cuando se permite y recupera el tema', async () => {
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

    it('restablece solo lo que cubre su alcance, guarda solo eso y deja el resto de cambios en pantalla', async () => {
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

    it('espera a un guardado en curso, para que restablecer no recupere lo que se estaba guardando', async () => {
      await start();
      service.set('radius', 'sharp');
      const saving = service.save();
      await service.reset('other');
      await saving;
      expect(store.saves.at(-1)).toMatchObject({ radius: 'sharp', animations: true });
      expect(service.hasChanges()).toBe(false);
    });

    it('restablece el tema solo desde su alcance, sin tocar ni guardar el documento', async () => {
      await start();
      service.set('radius', 'sharp');
      await service.reset('theme');
      expect(theme.setMode).toHaveBeenCalledWith('light');
      expect(theme.applyColor).toHaveBeenCalled();
      expect(service.preferences().radius).toBe('sharp');
      expect(store.save).not.toHaveBeenCalled();
    });

    it('cubre cada preferencia con un alcance y solo uno', () => {
      expect(Object.values(DESIGN_SCOPES).flat().sort()).toEqual(
        Object.keys(DEFAULT_DESIGN_PREFERENCES).sort(),
      );
    });

    it('restablece solo lo que hay en pantalla cuando el almacén no permite guardar', async () => {
      await start();
      store.canSave.set(false);
      service.set('radius', 'sharp');
      await service.reset();
      expect(service.preferences()).toEqual(DEFAULT_DESIGN_PREFERENCES);
      expect(store.save).not.toHaveBeenCalled();
    });
  });

  describe('un cambio hecho por otra persona', () => {
    it('conecta el notificador cuando el documento ya cargó', async () => {
      await start();
      expect(notifier.connect).toHaveBeenCalledTimes(1);
    });

    it('avisa al usuario cuando la plataforma tiene otra versión del diseño', async () => {
      await start({ version: 'v1', preferences: DEFAULT_DESIGN_PREFERENCES });
      notifier.emit('v1');
      expect(service.updateAvailable()).toBe(false);
      notifier.emit('v2');
      await Promise.resolve();
      expect(service.updateAvailable()).toBe(true);
    });

    it('no anuncia su propio guardado a quien lo hizo', async () => {
      await start();
      service.set('radius', 'sharp');
      await service.save();
      notifier.emit('v1');
      await Promise.resolve();
      expect(service.updateAvailable()).toBe(false);
    });

    it('espera a que termine un guardado en curso antes de comparar versiones', async () => {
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

    it('nunca aplica solo el diseño nuevo', async () => {
      await start({ version: 'v1', preferences: DEFAULT_DESIGN_PREFERENCES });
      service.set('radius', 'sharp');
      notifier.emit('v2');
      await Promise.resolve();
      expect(service.preferences().radius).toBe('sharp');
    });

    it('desconecta el notificador cuando se destruye el servicio', async () => {
      await start();
      TestBed.resetTestingModule();
      expect(notifier.disconnect).toHaveBeenCalled();
    });
  });
});
