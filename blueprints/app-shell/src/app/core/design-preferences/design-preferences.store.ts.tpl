import { InjectionToken, Signal, signal } from '@angular/core';
import type { DesignPreferences } from './design-preferences.service';

/** Lo que guarda la plataforma: las preferencias y la versión que identifica ese guardado (un ETag, una revisión, una fecha). */
export interface DesignPreferencesDocument {
  readonly version: string;
  /** No es de fiar: el servicio conserva solo los valores válidos, así un documento viejo o editado nunca rompe la página. */
  readonly preferences: unknown;
}

/**
 * Dónde vive el diseño de la plataforma: un documento para todos los usuarios, guardado por tu backend. El
 * administrador lo guarda y los demás lo cargan al arrancar la aplicación. Nunca es el almacenamiento del navegador,
 * que solo vería una persona.
 */
export interface DesignPreferencesStore {
  /** Quién puede pulsar "Guardar cambios": conéctalo con tus permisos. */
  readonly canSave: Signal<boolean>;
  /** El documento de la plataforma, o `null` mientras nadie haya guardado uno. Rechazar es lo mismo que `null`. */
  load(): Promise<DesignPreferencesDocument | null>;
  /** Guarda las preferencias para todos y responde con el documento, cuya `version` es la nueva. */
  save(preferences: DesignPreferences): Promise<DesignPreferencesDocument>;
}

/**
 * El almacén que tiene un proyecto hasta que conecta el suyo: el documento vive en memoria, así que un guardado dura hasta
 * que se recarga la página. Sin backend no hay otro sitio donde guardarlo; ver `docs/design-preferences.md`.
 */
export class MemoryDesignPreferencesStore implements DesignPreferencesStore {
  readonly canSave = signal(true).asReadonly();
  private document: DesignPreferencesDocument | null = null;
  private revision = 0;

  async load(): Promise<DesignPreferencesDocument | null> {
    return this.document;
  }

  async save(preferences: DesignPreferences): Promise<DesignPreferencesDocument> {
    this.document = { version: String(++this.revision), preferences };
    return this.document;
  }
}

export const DESIGN_PREFERENCES_STORE = new InjectionToken<DesignPreferencesStore>(
  'DESIGN_PREFERENCES_STORE',
  {
    providedIn: 'root',
    factory: () => new MemoryDesignPreferencesStore(),
  },
);
