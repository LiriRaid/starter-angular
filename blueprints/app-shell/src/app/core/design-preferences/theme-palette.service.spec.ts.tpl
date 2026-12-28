import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { ThemeService } from '@core/theme/theme.service';
import { DesignPreferencesService, type DesignPreferences } from './design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from './design-preferences.store';
import { ThemePaletteService } from './theme-palette.service';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  readonly saves: unknown[] = [];
  document: DesignPreferencesDocument | null = null;
  load = async (): Promise<DesignPreferencesDocument | null> => this.document;
  save = async (preferences: DesignPreferences): Promise<DesignPreferencesDocument> => {
    this.saves.push(preferences);
    return { version: `v${this.saves.length}`, preferences };
  };
}

describe('ThemePaletteService', () => {
  let store: FakeStore;
  let preferences: DesignPreferencesService;
  let palette: ThemePaletteService;
  let theme: ThemeService;
  const offered = (): string[] => theme.primaryColors().map((color) => color.label);

  const start = async (stored?: unknown): Promise<void> => {
    localStorage.clear();
    store = new FakeStore();
    if (stored) store.document = { version: 'v0', preferences: { palette: stored } };
    TestBed.configureTestingModule({
      providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }],
    });
    theme = TestBed.inject(ThemeService);
    palette = TestBed.inject(ThemePaletteService);
    preferences = TestBed.inject(DesignPreferencesService);
    await preferences.initialize();
  };

  it('ofrece la paleta de la plataforma desde el principio', async () => {
    await start({
      primary: {
        disabled: ['angular'],
        custom: [{ key: 'dorado', label: 'Dorado', hex: '#d4b072' }],
      },
    });
    expect(offered()).toContain('Dorado');
    expect(offered()).not.toContain('Angular');
    expect(preferences.hasChanges()).toBe(false);
  });

  it('añade, apaga y quita colores al momento, y los guarda con el diseño', async () => {
    await start();
    palette.add('primary', 'Dorado', 'D4B072');
    palette.toggle('primary', 'angular');
    expect(offered()).toContain('Dorado');
    expect(offered()).not.toContain('Angular');
    expect(palette.findCustom('primary', '#d4b072')).toBe('Dorado');
    expect(preferences.hasChanges()).toBe(true);
    await preferences.save();
    expect(store.saves[0]).toMatchObject({
      palette: {
        primary: { disabled: ['angular'], custom: [{ label: 'Dorado', hex: '#d4b072' }] },
      },
    });
    expect(preferences.hasChanges()).toBe(false);

    palette.toggle('primary', 'angular');
    palette.remove('primary', palette.palette().primary.custom[0]?.key ?? '');
    expect(offered()).toContain('Angular');
    expect(offered()).not.toContain('Dorado');
  });

  it('no añade nada que no sea un color, y nunca deja un grupo sin ninguno', async () => {
    await start();
    palette.add('surface', 'Nada', 'beige');
    expect(palette.palette().surface.custom).toEqual([]);
    for (const color of palette.colors().surface) palette.toggle('surface', color.key);
    const [last, ...others] = theme.surfaceColors();
    expect(others).toEqual([]);
    expect(palette.isLast('surface', last?.key ?? '')).toBe(true);
  });

  it('vuelve a la paleta del proyecto al restablecer su pestaña', async () => {
    await start({ primary: { disabled: ['angular', 'black'] } });
    await preferences.reset('theme');
    expect(offered()).toContain('Angular');
    expect(theme.primaryColorKey()).toBe('black');
    expect(store.saves.at(-1)).toMatchObject({ palette: { primary: { disabled: [] } } });
  });
});
