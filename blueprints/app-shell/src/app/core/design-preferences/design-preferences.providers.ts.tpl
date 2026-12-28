import {
  EnvironmentProviders,
  inject,
  makeEnvironmentProviders,
  provideAppInitializer,
} from '@angular/core';
import { DESIGN_CHANGE_NOTIFIER, type DesignChangeNotifier } from './design-change-notifier';
import { DesignPreferencesService } from './design-preferences.service';
import { DESIGN_PREFERENCES_STORE, type DesignPreferencesStore } from './design-preferences.store';
import { ThemePaletteService } from './theme-palette.service';

export interface DesignPreferencesOptions {
  /** Dónde vive el diseño de la plataforma. Corre en un contexto de inyección, así que puede usar `inject(HttpClient)`. Por defecto: en memoria. */
  readonly store?: () => DesignPreferencesStore;
  /** Cómo se avisa a los usuarios conectados de que el diseño cambió. Por defecto: a nadie, lo ven en la siguiente recarga. */
  readonly notifier?: () => DesignChangeNotifier;
}

/** Carga el diseño de la plataforma antes del primer dibujado y lo aplica. */
export const provideDesignPreferences = (
  options: DesignPreferencesOptions = {},
): EnvironmentProviders =>
  makeEnvironmentProviders([
    ...(options.store ? [{ provide: DESIGN_PREFERENCES_STORE, useFactory: options.store }] : []),
    ...(options.notifier
      ? [{ provide: DESIGN_CHANGE_NOTIFIER, useFactory: options.notifier }]
      : []),
    provideAppInitializer(() => {
      // Registra su parte del documento antes de que se cargue: el primer dibujado ya sale con los colores de la plataforma.
      inject(ThemePaletteService);
      return inject(DesignPreferencesService).initialize();
    }),
  ]);
