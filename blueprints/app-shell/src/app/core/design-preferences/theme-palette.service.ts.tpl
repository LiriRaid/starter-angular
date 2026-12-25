import { Injectable, computed, inject } from '@angular/core';
import { PaletteDraft } from '@core/theme/palette-draft';
import { PALETTE_GROUPS, sanitizePalette, type ThemePalette } from '@core/theme/theme-palette';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';
import { ThemeService } from '@core/theme/theme.service';
import { DesignPreferencesService, type DesignDocumentPart } from './design-preferences.service';

/**
 * La paleta mientras se edita. Vive en el documento del diseño, bajo `palette`: "Guardar cambios" la guarda para toda la
 * plataforma y el "Restablecer" de Tema devuelve la de `theme-palette.initial.ts`. Cada cambio se ve al instante, porque
 * `ThemeService` ofrece los colores que quedan encendidos.
 */
@Injectable({ providedIn: 'root' })
export class ThemePaletteService extends PaletteDraft implements DesignDocumentPart {
  readonly key = 'palette';
  readonly scope = 'theme';
  protected readonly keyPrefix = 'c';

  private readonly theme = inject(ThemeService);

  constructor() {
    super(sanitizePalette(INITIAL_THEME_PALETTE));
    inject(DesignPreferencesService).register(this);
  }

  load(stored: unknown): void {
    this.saved.set(sanitizePalette(stored ?? INITIAL_THEME_PALETTE));
    this.write(this.saved());
  }

  reset(): void {
    this.write(sanitizePalette(INITIAL_THEME_PALETTE));
  }

  /** Cuántos colores agregados se perderían al restablecer: los que no son de la paleta con la que empieza el proyecto. */
  readonly addedCount = computed(
    () =>
      PALETTE_GROUPS.flatMap((group) =>
        this.draft()[group].custom.filter(
          (color) =>
            !INITIAL_THEME_PALETTE[group].custom.some((initial) => initial.key === color.key),
        ),
      ).length,
  );

  protected write(palette: ThemePalette): void {
    this.draft.set(palette);
    this.theme.setPalette(palette);
  }
}
