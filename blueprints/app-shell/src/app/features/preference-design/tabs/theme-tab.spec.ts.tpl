import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { ThemeTab } from './theme-tab';

describe('ThemeTab', () => {
  let fixture: ComponentFixture<ThemeTab>;
  let palette: ThemePaletteService;
  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const button = (name: string): HTMLButtonElement =>
    Array.from(element().querySelectorAll('button')).find(
      (candidate) =>
        (candidate.getAttribute('aria-label') ?? candidate.textContent)?.trim() === name,
    ) as HTMLButtonElement;
  const swatches = (group: string): string[] =>
    Array.from(element().querySelectorAll(`[role="group"][aria-label="${group}"] button`)).map(
      (swatch) => swatch.getAttribute('aria-label') ?? '',
    );
  const click = async (name: string): Promise<void> => {
    button(name).click();
    await fixture.whenStable();
  };
  const write = (id: string, value: string): void => {
    const input = element().querySelector(`#${id}`) as HTMLInputElement;
    input.value = value;
    input.dispatchEvent(new Event('input', { bubbles: true }));
  };

  beforeEach(async () => {
    localStorage.clear();
    palette = TestBed.inject(ThemePaletteService);
    fixture = TestBed.createComponent(ThemeTab);
    await fixture.whenStable();
  });

  it('groups the backoffice palette and color mode with dividers and gap, not padding', () => {
    const container = element().querySelector('[data-theme-settings-container]');
    const backofficePalette = container?.querySelector('[data-backoffice-palette-group]');
    const mode = container?.querySelector('[data-mode-group]');

    expect(container).not.toBeNull();
    expect(backofficePalette?.textContent).toContain('Paleta de colores para Backoffice');
    expect(backofficePalette?.querySelectorAll('sa-divider')).toHaveLength(1);
    expect(container?.querySelectorAll(':scope > sa-divider').length).toBeGreaterThanOrEqual(1);
    expect(mode?.classList.contains('pt-4')).toBe(false);
    expect(mode?.classList.contains('border-t')).toBe(false);
  });

  it('opens the palette of one row at a time', async () => {
    expect(element().querySelector('[data-palette-scope="backoffice"]')).toBeNull();
    await click('Editar los colores de Color principal');
    await click('Editar los colores de Superficie');
    expect(element().querySelectorAll('[data-palette-scope="backoffice"]')).toHaveLength(1);
    expect(button('Editar los colores de Superficie').getAttribute('aria-expanded')).toBe('true');
    expect(button('Editar los colores de Color principal').getAttribute('aria-expanded')).toBe(
      'false',
    );
  });

  it('stops offering a colour that is turned off', async () => {
    await click('Editar los colores de Color principal');
    await click('Ofrecer Angular');
    expect(swatches('Color principal')).not.toContain('Color Angular');
    await click('Ofrecer Angular');
    expect(swatches('Color principal')).toContain('Color Angular');
  });

  it('adds a colour with its name and deletes it', async () => {
    await click('Editar los colores de Color principal');
    write('palette-primary-name', 'Dorado champán');
    write('palette-primary-hex', '#D4B072');
    await fixture.whenStable();
    await click('Agregar color');
    expect(swatches('Color principal')).toContain('Color Dorado champán');
    expect(button('Borrar Angular')).toBeUndefined();
    await click('Borrar Dorado champán');
    expect(swatches('Color principal')).not.toContain('Color Dorado champán');
  });

  it('says why a colour is not added', async () => {
    await click('Editar los colores de Superficie');
    const alert = (): string | undefined =>
      element().querySelector('[role="alert"]')?.textContent?.trim();
    await click('Agregar color');
    expect(alert()).toContain('#d4b072');
    palette.add('surface', 'Marfil', '#faf8f4');
    write('palette-surface-hex', 'faf8f4');
    await fixture.whenStable();
    await click('Agregar color');
    expect(alert()).toContain('Marfil');
    expect(palette.palette().surface.custom).toHaveLength(1);
  });
});
