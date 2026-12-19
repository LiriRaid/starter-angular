import { Injectable, computed, inject, signal } from '@angular/core';
import { allColors, enabledColors, normalizeHex, sanitizePalette, type PaletteGroup, type PaletteGroupState, type ThemePalette } from '@core/theme/theme-palette';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { DesignPreferencesService, type DesignDocumentPart } from '@core/design-preferences/design-preferences.service';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';

const EMPTY: ThemePalette = sanitizePalette(undefined);
const newKey = (): string => `store-${Date.now().toString(36)}${Math.random().toString(36).slice(2, 8)}`;

/** Paleta exclusiva de la tienda. La primera carga copia la del backoffice una sola vez; nunca escribe en ThemeService. */
@Injectable({ providedIn: 'root' })
export class StorePaletteService implements DesignDocumentPart {
  readonly key = 'storePalette';
  readonly scope = 'store-appearance';

  private readonly backoffice = inject(ThemePaletteService);
  private readonly draft = signal<ThemePalette>(EMPTY);
  private readonly saved = signal<ThemePalette>(EMPTY);

  readonly palette = this.draft.asReadonly();
  readonly colors = computed(() => ({ primary: allColors(this.draft(), 'primary'), surface: allColors(this.draft(), 'surface') }));
  readonly offeredColors = computed(() => ({ primary: enabledColors(this.draft(), 'primary'), surface: enabledColors(this.draft(), 'surface') }));

  constructor() {
    inject(DesignPreferencesService).register(this);
  }

  load(stored: unknown): void {
    const initial = sanitizePalette(stored === undefined ? this.backoffice.value() : stored);
    this.saved.set(initial);
    this.draft.set(initial);
  }

  value(): ThemePalette { return this.draft(); }
  hasChanges(): boolean { return JSON.stringify(this.draft()) !== JSON.stringify(this.saved()); }
  markSaved(): void { this.saved.set(this.draft()); }
  reset(): void { this.draft.set(sanitizePalette(INITIAL_THEME_PALETTE)); }

  isEnabled(group: PaletteGroup, key: string): boolean { return !this.draft()[group].disabled.includes(key); }
  isLast(group: PaletteGroup, key: string): boolean { return this.isEnabled(group, key) && enabledColors(this.draft(), group).length === 1; }
  toggle(group: PaletteGroup, key: string): void {
    if (this.isLast(group, key)) return;
    this.patch(group, ({ disabled, custom }) => ({ custom, disabled: disabled.includes(key) ? disabled.filter((other) => other !== key) : [...disabled, key] }));
  }
  findCustom(group: PaletteGroup, hex: string): string | undefined {
    const color = normalizeHex(hex);
    return this.draft()[group].custom.find((other) => other.hex === color)?.label;
  }
  add(group: PaletteGroup, label: string, hex: string): void {
    const color = normalizeHex(hex);
    if (color) this.patch(group, ({ disabled, custom }) => ({ disabled, custom: [...custom, { key: newKey(), label, hex: color }] }));
  }
  remove(group: PaletteGroup, key: string): void {
    if (!this.isLast(group, key)) this.patch(group, ({ disabled, custom }) => ({ disabled, custom: custom.filter((color) => color.key !== key) }));
  }

  private patch(group: PaletteGroup, change: (state: PaletteGroupState) => PaletteGroupState): void {
    this.draft.set(sanitizePalette({ ...this.draft(), [group]: change(this.draft()[group]) }));
  }
}
