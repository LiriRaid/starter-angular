import { TestBed } from '@angular/core/testing';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { sanitizePalette } from '@core/theme/theme-palette';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';
import { StorePaletteService } from './store-palette.service';

describe('StorePaletteService', () => {
  it('belongs to the ecommerce appearance reset scope', () => {
    TestBed.configureTestingModule({ providers: [
      { provide: ThemePaletteService, useValue: { value: () => sanitizePalette(undefined) } },
      { provide: DesignPreferencesService, useValue: { register: (part: { load(value: unknown): void }) => part.load(undefined) } },
    ] });
    expect(TestBed.inject(StorePaletteService).scope).toBe('store-appearance');
  });
  it('copies the backoffice palette once into its own draft and never writes back to it', () => {
    const source = sanitizePalette({ primary: { custom: [{ key: 'source-orange', label: 'Naranja BO', hex: '#f97316' }] } });
    const backoffice = { value: vi.fn(() => source) };
    let registered: { load(stored: unknown): void } | undefined;
    TestBed.configureTestingModule({
      providers: [
        { provide: ThemePaletteService, useValue: backoffice },
        { provide: DesignPreferencesService, useValue: { register: (part: { load(stored: unknown): void }) => { registered = part; part.load(undefined); } } },
      ],
    });
    const store = TestBed.inject(StorePaletteService);
    expect(store.palette().primary.custom[0]?.hex).toBe('#f97316');
    store.add('primary', 'Rojo tienda', '#dc2626');
    expect(store.palette().primary.custom.some((color) => color.hex === '#dc2626')).toBe(true);
    expect(backoffice.value).toHaveBeenCalledTimes(1);
    expect(registered).toBeDefined();
    expect(store.hasChanges()).toBe(true);
  });

  it('loads and resets the independently saved ecommerce palette', () => {
    const source = sanitizePalette({ primary: { custom: [{ key: 'source-blue', label: 'Azul BO', hex: '#2563eb' }] } });
    TestBed.configureTestingModule({
      providers: [
        { provide: ThemePaletteService, useValue: { value: () => source } },
        { provide: DesignPreferencesService, useValue: { register: (part: { load(stored: unknown): void }) => part.load(undefined) } },
      ],
    });
    const store = TestBed.inject(StorePaletteService);
    const saved = sanitizePalette({ primary: { custom: [{ key: 'ecom-pink', label: 'Rosa tienda', hex: '#ec4899' }] } });
    store.load(saved);
    expect(store.palette().primary.custom[0]?.hex).toBe('#ec4899');
    store.add('primary', 'Negro', '#000000');
    store.reset();
    expect(store.palette()).toEqual(INITIAL_THEME_PALETTE);
  });
});
