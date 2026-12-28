import { computed, signal, type WritableSignal } from '@angular/core';

import {
  allColors,
  enabledColors,
  normalizeHex,
  sanitizePalette,
  type PaletteGroup,
  type PaletteGroupState,
  type ThemePalette,
} from './theme-palette';

/**
 * Una paleta mientras se edita: el borrador frente a lo guardado, y encender, apagar, agregar y borrar colores. Quien la
 * extiende decide de dónde se carga, a qué vuelve y, en `write`, qué pasa con cada cambio.
 */
export abstract class PaletteDraft {
  /** Con qué empiezan las claves de los colores agregados. */
  protected abstract readonly keyPrefix: string;

  protected readonly draft: WritableSignal<ThemePalette>;
  protected readonly saved: WritableSignal<ThemePalette>;

  readonly palette;
  readonly colors = computed(() => ({
    primary: allColors(this.draft(), 'primary'),
    surface: allColors(this.draft(), 'surface'),
  }));

  constructor(initial: ThemePalette) {
    this.draft = signal(initial);
    this.saved = signal(initial);
    this.palette = this.draft.asReadonly();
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
    if (!color) return;
    const key = `${this.keyPrefix}-${Date.now().toString(36)}${Math.random().toString(36).slice(2, 8)}`;
    this.patch(group, ({ disabled, custom }) => ({
      disabled,
      custom: [...custom, { key, label, hex: color }],
    }));
  }

  remove(group: PaletteGroup, key: string): void {
    if (this.isLast(group, key)) return;
    this.patch(group, ({ disabled, custom }) => ({
      disabled,
      custom: custom.filter((color) => color.key !== key),
    }));
  }

  protected abstract write(palette: ThemePalette): void;

  private patch(
    group: PaletteGroup,
    change: (state: PaletteGroupState) => PaletteGroupState,
  ): void {
    this.write(sanitizePalette({ ...this.draft(), [group]: change(this.draft()[group]) }));
  }
}
