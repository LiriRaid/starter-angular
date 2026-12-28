import { DOCUMENT } from '@angular/common';
import { Injectable, computed, inject, signal } from '@angular/core';
import {
  allColors,
  colorRamp,
  enabledColors,
  readableOn,
  sanitizePalette,
  visibleOn,
  type ThemePalette,
} from './theme-palette';
import { INITIAL_THEME_PALETTE } from './theme-palette.initial';
import {
  DEFAULT_PRIMARY_COLOR_KEY,
  DEFAULT_SURFACE_COLOR_KEY,
  type ThemeColor,
} from './theme-palettes';
import {
  getStoredPrimaryColorKey,
  getStoredSurfaceColorKey,
  getStoredThemeMode,
  setStoredPrimaryColorKey,
  setStoredSurfaceColorKey,
  setStoredThemeMode,
} from './theme-preferences.storage';

export type ThemeMode = 'light' | 'dark';

/** How much an added primary has to stand out from the surface. In light it takes less, so a gold or a yellow stays as it is. */
const DARK_ACCENT_CONTRAST = 3;
const LIGHT_ACCENT_CONTRAST = 1.8;

@Injectable({ providedIn: 'root' })
export class ThemeService {
  private readonly document = inject(DOCUMENT);
  private readonly rootElement = this.document.documentElement;

  readonly mode = signal<ThemeMode>('dark');
  readonly primaryColorKey = signal<string>(DEFAULT_PRIMARY_COLOR_KEY);
  readonly surfaceColorKey = signal<string>(DEFAULT_SURFACE_COLOR_KEY);

  /** What the user chose, which the palette may not offer right now. */
  private chosenColor = DEFAULT_PRIMARY_COLOR_KEY;
  private chosenSurface = DEFAULT_SURFACE_COLOR_KEY;

  private readonly palette = signal<ThemePalette>(sanitizePalette(INITIAL_THEME_PALETTE));
  /** Los colores que se pueden elegir: los encendidos de la paleta. */
  readonly primaryColors = computed(() => enabledColors(this.palette(), 'primary'));
  readonly surfaceColors = computed(() => enabledColors(this.palette(), 'surface'));
  /** Todos los de la paleta, también los apagados: lo que ya usa uno lo sigue pintando. */
  readonly paletteColors = computed(() => ({
    primary: allColors(this.palette(), 'primary'),
    surface: allColors(this.palette(), 'surface'),
  }));

  initialize(): void {
    this.chosenColor = getStoredPrimaryColorKey();
    this.chosenSurface = getStoredSurfaceColorKey();
    this.initMode();
    this.paintSurface();
  }

  /**
   * Pinta las variables de la aplicación (`--sa-surface-*`, `--sa-primary-*`) para el modo que ya fijó quien manda sobre él (la
   * tienda). Sin ellas los componentes que las usan (tooltip, popover, búsqueda, paneles) quedan sin fondo ni borde. No cambia la
   * clase `dark` ni guarda nada; el modo y los colores de la tienda siguen siendo suyos.
   */
  paintTokens(mode: ThemeMode): void {
    this.mode.set(mode);
    this.paintSurface();
  }

  // ── Mode ──────────────────────────────────────────────

  toggleMode(): void {
    this.setMode(this.mode() === 'dark' ? 'light' : 'dark');
  }

  setMode(mode: ThemeMode): void {
    this.applyMode(mode, true);
    setStoredThemeMode(mode);
  }

  // ── Palette ───────────────────────────────────────────

  /** Changes the colours on offer. The choice of the user is kept, so a colour that is turned off and on comes back. */
  setPalette(palette: ThemePalette): void {
    this.palette.set(palette);
    this.paintSurface();
  }

  // ── Primary color ─────────────────────────────────────

  applyColor(key: string): void {
    this.chosenColor = key;
    setStoredPrimaryColorKey(key);
    this.paintColor();
  }

  // ── Surface color ─────────────────────────────────────

  applySurface(key: string): void {
    this.chosenSurface = key;
    setStoredSurfaceColorKey(key);
    this.paintSurface();
  }

  // ── Private ───────────────────────────────────────────

  private initMode(): void {
    const saved = getStoredThemeMode();
    const resolved = saved
      ? saved
      : globalThis.matchMedia?.('(prefers-color-scheme: dark)').matches
        ? 'dark'
        : 'light';
    this.applyMode(resolved, false);
  }

  /** A key the palette does not offer gives the default colour and, without it, the first one. */
  private pick(colors: readonly ThemeColor[], key: string, fallback: string): ThemeColor {
    return (colors.find((color) => color.key === key) ??
      colors.find((color) => color.key === fallback) ??
      colors[0]) as ThemeColor;
  }

  /** An added colour that would be lost on the surface of the mode is painted with the closest tone that is seen. */
  private paintColor(): void {
    const color = this.pick(this.primaryColors(), this.chosenColor, DEFAULT_PRIMARY_COLOR_KEY);
    const dark = this.mode() === 'dark';
    const surface = this.pick(
      this.surfaceColors(),
      this.chosenSurface,
      DEFAULT_SURFACE_COLOR_KEY,
    ).palette;
    const darkText = surface['900'] ?? '#171717';
    const accent = color.custom
      ? visibleOn(
          color.swatch,
          dark ? darkText : '#ffffff',
          dark ? DARK_ACCENT_CONTRAST : LIGHT_ACCENT_CONTRAST,
        )
      : color.swatch;
    this.applyPrimaryPaletteVars(
      accent === color.swatch ? color.palette : colorRamp(accent, 'primary'),
    );
    // The one semantic token that changes between light and dark: white in light, the 900 shade of the chosen surface
    // palette in dark. On an added colour, the one of the two that is read best.
    this.rootElement.style.setProperty(
      '--sa-primary-contrast-color',
      color.custom ? readableOn(accent, darkText) : dark ? darkText : '#ffffff',
    );
    // Attributes, not `dataset`: the DOM of the server renderer has no `dataset`.
    this.rootElement.setAttribute('data-primary-color', color.key);
    this.primaryColorKey.set(color.key);
  }

  private paintSurface(): void {
    const color = this.pick(this.surfaceColors(), this.chosenSurface, DEFAULT_SURFACE_COLOR_KEY);
    this.rootElement.setAttribute('data-surface-color', color.key);
    this.surfaceColorKey.set(color.key);
    this.applySurfacePaletteVars(color.palette);
    this.paintColor();
  }

  private applyMode(mode: ThemeMode, withTransitionGuard: boolean): void {
    if (withTransitionGuard) this.rootElement.classList.add('theme-switching');
    this.mode.set(mode);
    this.rootElement.classList.toggle('dark', mode === 'dark');
    this.paintColor();
    if (withTransitionGuard) {
      requestAnimationFrame(() =>
        requestAnimationFrame(() => this.rootElement.classList.remove('theme-switching')),
      );
    }
  }

  /** Sets the 50-950 ramp of the chosen palette and the semantic tokens derived from it:
   *  color = 500, hover = 600, active = 700, the same in light and dark. */
  private applyPrimaryPaletteVars(palette: Record<string, string>): void {
    for (const [shade, value] of Object.entries(palette)) {
      this.rootElement.style.setProperty(`--sa-primary-${shade}`, value);
    }

    this.rootElement.style.setProperty('--sa-primary-color', palette['500']);
    this.rootElement.style.setProperty('--sa-primary-hover-color', palette['600']);
    this.rootElement.style.setProperty('--sa-primary-active-color', palette['700']);
  }

  /** Sets the 50-950 ramp of the chosen surface palette. */
  private applySurfacePaletteVars(palette: Record<string, string>): void {
    for (const [shade, value] of Object.entries(palette)) {
      this.rootElement.style.setProperty(`--sa-surface-${shade}`, value);
    }
  }
}
