import { TestBed } from '@angular/core/testing';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { sanitizePalette } from '@core/theme/theme-palette';
import { StorePaletteService } from './store-palette.service';
import { STORE_INITIAL_PALETTE } from './store-palette.initial';

describe('StorePaletteService', () => {
  it('belongs to the ecommerce appearance reset scope', () => {
    TestBed.configureTestingModule({
      providers: [
        { provide: ThemePaletteService, useValue: { value: () => sanitizePalette(undefined) } },
        {
          provide: DesignPreferencesService,
          useValue: { register: (part: { load(value: unknown): void }) => part.load(undefined) },
        },
      ],
    });
    expect(TestBed.inject(StorePaletteService).scope).toBe('store-appearance');
  });
  const start = (backoffice = { value: vi.fn(() => sanitizePalette(undefined)) }): StorePaletteService => {
    TestBed.configureTestingModule({
      providers: [
        { provide: ThemePaletteService, useValue: backoffice },
        {
          provide: DesignPreferencesService,
          useValue: { register: (part: { load(stored: unknown): void }) => part.load(undefined) },
        },
      ],
    });
    return TestBed.inject(StorePaletteService);
  };

  it('starts with the colors of the brand in both groups and every color of the application turned off', () => {
    const store = start();
    for (const group of ['primary', 'surface'] as const) {
      expect(store.offeredColors()[group].map((color) => [color.label, color.swatch])).toEqual([
        ['Negro', '#171717'],
        ['Dorado champán', '#d6b477'],
        ['Beige', '#ede0cf'],
        ['Marfil', '#faf8f4'],
        ['Blanco', '#ffffff'],
      ]);
    }
    expect(store.isEnabled('primary', 'black')).toBe(false);
    expect(store.isEnabled('surface', 'slate')).toBe(false);
  });

  it('does not take the palette of the backoffice, which keeps its own colors', () => {
    const backoffice = { value: vi.fn(() => sanitizePalette({ primary: { custom: [{ key: 'bo-naranja', label: 'Naranja', hex: '#f97316' }] } })) };
    const store = start(backoffice);
    expect(backoffice.value).not.toHaveBeenCalled();
    expect(store.colors().primary.some((color) => color.key === 'bo-naranja')).toBe(false);
  });

  it('keeps the colors of the application available to turn on again, and the new ones as the base of the palette', () => {
    const store = start();
    store.toggle('primary', 'black');
    expect(store.isEnabled('primary', 'black')).toBe(true);
    expect(store.hasChanges()).toBe(true);
  });

  it('loads the independently saved ecommerce palette and resets to the one of the brand', () => {
    const store = start();
    const saved = sanitizePalette({
      primary: { custom: [{ key: 'ecom-pink', label: 'Rosa tienda', hex: '#ec4899' }] },
    });
    store.load(saved);
    expect(store.palette().primary.custom[0]?.hex).toBe('#ec4899');
    store.add('primary', 'Negro', '#000000');
    store.reset();
    expect(store.palette()).toEqual(sanitizePalette(STORE_INITIAL_PALETTE));
  });
});
