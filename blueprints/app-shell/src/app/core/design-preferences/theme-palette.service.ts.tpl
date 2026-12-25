import { Injectable, computed, inject, signal } from '@angular/core';
import {
  PALETTE_GROUPS,
  allColors,
  enabledColors,
  normalizeHex,
  sanitizePalette,
  type PaletteGroup,
  type PaletteGroupState,
  type ThemePalette,
} from '@core/theme/theme-palette';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';
import { ThemeService } from '@core/theme/theme.service';
import { DesignPreferencesService, type DesignDocumentPart } from './design-preferences.service';

const newKey = (): string =>
  `c-${Date.now().toString(36)}${Math.random().toString(36).slice(2, 8)}`;

/**
 * La paleta mientras se edita. Vive en el documento del diseño, bajo `palette`: "Guardar cambios" la guarda para toda la
 * plataforma y el "Restablecer" de Tema devuelve la de `theme-palette.initial.ts`. Cada cambio se ve al instante, porque
 * `ThemeService` ofrece los colores que quedan encendidos.
 */
@Injectable({ providedIn: 'root' })
export class ThemePaletteService implements DesignDocumentPart {
  readonly key = 'palette';
  readonly scope = 'theme';

  private readonly theme = inject(ThemeService);
  private readonly draft = signal<ThemePalette>(sanitizePalette(INITIAL_THEME_PALETTE));
  private readonly saved = signal<ThemePalette>(this.draft());

  readonly palette = this.draft.asReadonly();
  readonly colors = computed(() => ({
    primary: allColors(this.draft(), 'primary'),
    surface: allColors(this.draft(), 'surface'),
  }));

  constructor() {
    inject(DesignPreferencesService).register(this);
  }

  load(stored: unknown): void {
    this.saved.set(sanitizePalette(stored ?? INITIAL_THEME_PALETTE));
    this.write(this.saved());
  }

  value(): ThemePalette {
    return this.draft();
  }

  hasChanges(): boolean {
    return JSON.stringify(this.draft()) !== JSON.stringify(this.saved());
  }

  markSaved(): void {
    this.saved.set(this.draft());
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

  isEnabled(group: PaletteGroup, key: string): boolean {
    return !this.draft()[group].disabled.includes(key);
  }

  /** El único color encendido de un grupo: no se apaga ni se borra, porque no quedaría ninguno que elegir. */
  isLast(group: PaletteGroup, key: string): boolean {
    return this.isEnabled(group, key) && enabledColors(this.draft(), group).length === 1;
  }

  toggle(group: PaletteGroup, key: string): void {
    if (this.isLast(group, key)) return;
    this.patch(group, ({ disabled, custom }) => ({
      custom,
      disabled: disabled.includes(key)
        ? disabled.filter((other) => other !== key)
        : [...disabled, key],
    }));
  }

  /** El color agregado de un grupo que ya es ese, si lo hay. */
  findCustom(group: PaletteGroup, hex: string): string | undefined {
    const color = normalizeHex(hex);
    return this.draft()[group].custom.find((other) => other.hex === color)?.label;
  }

  /** Agrega un color; uno que no es `#rrggbb` no cambia nada. */
  add(group: PaletteGroup, label: string, hex: string): void {
    const color = normalizeHex(hex);
    if (color)
      this.patch(group, ({ disabled, custom }) => ({
        disabled,
        custom: [...custom, { key: newKey(), label, hex: color }],
      }));
  }

  remove(group: PaletteGroup, key: string): void {
    if (this.isLast(group, key)) return;
    this.patch(group, ({ disabled, custom }) => ({
      disabled,
      custom: custom.filter((color) => color.key !== key),
    }));
  }

  private patch(
    group: PaletteGroup,
    change: (state: PaletteGroupState) => PaletteGroupState,
  ): void {
    this.write(sanitizePalette({ ...this.draft(), [group]: change(this.draft()[group]) }));
  }

  private write(palette: ThemePalette): void {
    this.draft.set(palette);
    this.theme.setPalette(palette);
  }
}
