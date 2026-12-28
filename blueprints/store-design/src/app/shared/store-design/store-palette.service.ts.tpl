import { Injectable, computed, inject } from '@angular/core';
import { PaletteDraft } from '@core/theme/palette-draft';
import { enabledColors, sanitizePalette, type ThemePalette } from '@core/theme/theme-palette';
import {
  DesignPreferencesService,
  type DesignDocumentPart,
} from '@core/design-preferences/design-preferences.service';
import { STORE_INITIAL_PALETTE } from './store-palette.initial';

/** Paleta exclusiva de la tienda: empieza con la de su marca (`STORE_INITIAL_PALETTE`) y nunca lee ni escribe la del backoffice. */
@Injectable({ providedIn: 'root' })
export class StorePaletteService extends PaletteDraft implements DesignDocumentPart {
  readonly key = 'storePalette';
  readonly scope = 'store-appearance';
  protected readonly keyPrefix = 'store';

  readonly offeredColors = computed(() => ({
    primary: enabledColors(this.draft(), 'primary'),
    surface: enabledColors(this.draft(), 'surface'),
  }));

  constructor() {
    super(sanitizePalette(undefined));
    inject(DesignPreferencesService).register(this);
  }

  load(stored: unknown): void {
    const initial = sanitizePalette(stored === undefined ? STORE_INITIAL_PALETTE : stored);
    this.saved.set(initial);
    this.draft.set(initial);
  }

  reset(): void {
    this.draft.set(sanitizePalette(STORE_INITIAL_PALETTE));
  }

  protected write(palette: ThemePalette): void {
    this.draft.set(palette);
  }
}
