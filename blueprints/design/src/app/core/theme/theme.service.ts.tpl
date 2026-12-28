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

/** Cuánto tiene que destacar un primario añadido sobre la superficie. En claro hace falta menos, así un dorado o un amarillo se quedan como son. */
const DARK_ACCENT_CONTRAST = 3;
const LIGHT_ACCENT_CONTRAST = 1.8;

@Injectable({ providedIn: 'root' })
export class ThemeService {
  private readonly document = inject(DOCUMENT);
  private readonly rootElement = this.document.documentElement;

  readonly mode = signal<ThemeMode>('dark');
  readonly primaryColorKey = signal<string>(DEFAULT_PRIMARY_COLOR_KEY);
  readonly surfaceColorKey = signal<string>(DEFAULT_SURFACE_COLOR_KEY);

  /** Lo que eligió el usuario, que la paleta puede no ofrecer ahora mismo. */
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

  /** Cambia los colores disponibles. La elección del usuario se conserva, así un color que se apaga y se activa vuelve. */
  setPalette(palette: ThemePalette): void {
    this.palette.set(palette);
    this.paintSurface();
  }

  // ── Color primario ─────────────────────────────────────

  applyColor(key: string): void {
    this.chosenColor = key;
    setStoredPrimaryColorKey(key);
    this.paintColor();
  }

  // ── Color de superficie ────────────────────────────────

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

  /** Una clave que la paleta no ofrece da el color por defecto y, sin él, el primero. */
  private pick(colors: readonly ThemeColor[], key: string, fallback: string): ThemeColor {
    return (colors.find((color) => color.key === key) ??
      colors.find((color) => color.key === fallback) ??
      colors[0]) as ThemeColor;
  }

  /** Un color añadido que se perdería sobre la superficie del modo se pinta con el tono más cercano que se ve. */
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
    // El único valor semántico que cambia entre claro y oscuro: blanco en claro, el tono 900 de la paleta de superficie
    // elegida en oscuro. En un color añadido, el de los dos que mejor se lee.
    this.rootElement.style.setProperty(
      '--sa-primary-contrast-color',
      color.custom ? readableOn(accent, darkText) : dark ? darkText : '#ffffff',
    );
    // Atributos, no `dataset`: el DOM del renderizado en servidor no tiene `dataset`.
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

  /** Pone la escala 50-950 de la paleta elegida y los valores semánticos derivados:
   *  color = 500, hover = 600, active = 700, iguales en claro y oscuro. */
  private applyPrimaryPaletteVars(palette: Record<string, string>): void {
    for (const [shade, value] of Object.entries(palette)) {
      this.rootElement.style.setProperty(`--sa-primary-${shade}`, value);
    }

    this.rootElement.style.setProperty('--sa-primary-color', palette['500']);
    this.rootElement.style.setProperty('--sa-primary-hover-color', palette['600']);
    this.rootElement.style.setProperty('--sa-primary-active-color', palette['700']);
  }

  /** Pone la escala 50-950 de la paleta de superficie elegida. */
  private applySurfacePaletteVars(palette: Record<string, string>): void {
    for (const [shade, value] of Object.entries(palette)) {
      this.rootElement.style.setProperty(`--sa-surface-${shade}`, value);
    }
  }
}
