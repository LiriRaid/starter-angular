import { TestBed } from '@angular/core/testing';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { StorePaletteEditor } from './store-palette-editor';

describe('StorePaletteEditor', () => {
  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        { provide: ThemePaletteService, useValue: { value: () => ({}) } },
        {
          provide: DesignPreferencesService,
          useValue: { register: (part: { load(stored: unknown): void }) => part.load(undefined) },
        },
      ],
    });
  });

  it('summarizes offered colors and opens one editable palette at a time', async () => {
    const fixture = TestBed.createComponent(StorePaletteEditor);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const editPrimary = (): HTMLButtonElement =>
      element.querySelector(
        '[aria-label="Editar los colores de Color principal"]',
      ) as HTMLButtonElement;
    const editSurface = (): HTMLButtonElement =>
      element.querySelector('[aria-label="Editar los colores de Superficie"]') as HTMLButtonElement;

    expect(element.querySelectorAll('sa-divider')).toHaveLength(2);
    expect(element.querySelector('[data-store-palette-divider]')).not.toBeNull();
    expect(
      element.querySelectorAll('[data-store-color="primary"] [role="listitem"]'),
    ).not.toHaveLength(0);
    expect(element.querySelector('[data-palette-scope="ecommerce"]')).toBeNull();
    expect(editPrimary().getAttribute('aria-expanded')).toBe('false');

    editPrimary().click();
    await fixture.whenStable();
    expect(element.querySelectorAll('[data-palette-scope="ecommerce"]')).toHaveLength(1);
    expect(editPrimary().getAttribute('aria-expanded')).toBe('true');

    editSurface().click();
    await fixture.whenStable();
    expect(element.querySelectorAll('[data-palette-scope="ecommerce"]')).toHaveLength(1);
    expect(editPrimary().getAttribute('aria-expanded')).toBe('false');
    expect(editSurface().getAttribute('aria-expanded')).toBe('true');

    editSurface().click();
    await fixture.whenStable();
    expect(element.querySelector('[data-palette-scope="ecommerce"]')).toBeNull();
    expect(editSurface().getAttribute('aria-expanded')).toBe('false');
  });
});
