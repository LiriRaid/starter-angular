import { Signal, signal } from '@angular/core';
import type { DesignPreferences } from './design-preferences.service';
import type { DesignPreferencesDocument, DesignPreferencesStore } from './design-preferences.store';

export interface HttpDesignPreferencesStoreOptions {
  /** El endpoint del documento, por ejemplo `/api/design-preferences` (ver `docs/design-preferences.md`). */
  readonly url: string;
  /** Cabeceras de cada petición, como el token de la sesión. */
  readonly headers?: () => Record<string, string>;
  /** Quién puede pulsar "Guardar cambios". Por defecto: todos; el servidor responde 403 a quien no pueda. */
  readonly canSave?: Signal<boolean>;
  /** Reemplaza a `fetch`; para las pruebas. */
  readonly fetch?: typeof fetch;
}

/** `{ version, preferences }`, o `null` cuando el servidor respondió sin documento. */
const toDocument = (body: unknown): DesignPreferencesDocument => {
  const { version, preferences } = (body ?? {}) as Record<string, unknown>;
  if (typeof version !== 'string') throw new Error('El documento de diseño no tiene versión.');
  return { version, preferences };
};

/**
 * El diseño de la plataforma en tu servidor, sobre `fetch` (no necesita módulo y lleva las cookies). `GET` trae
 * el documento y `PUT` lo guarda; el contrato del endpoint está en `docs/design-preferences.md`. Para `HttpClient` y
 * sus interceptores, escribe un almacén que lo inyecte: el contrato es la interfaz, esta es una implementación.
 */
export class HttpDesignPreferencesStore implements DesignPreferencesStore {
  readonly canSave: Signal<boolean>;

  constructor(private readonly options: HttpDesignPreferencesStoreOptions) {
    this.canSave = options.canSave ?? signal(true).asReadonly();
  }

  async load(): Promise<DesignPreferencesDocument | null> {
    const response = await this.request({ method: 'GET' });
    if (response.status === 404 || response.status === 204) return null;
    if (!response.ok) throw new Error(`No se pudo cargar el diseño (${response.status}).`);
    return toDocument(await response.json());
  }

  async save(preferences: DesignPreferences): Promise<DesignPreferencesDocument> {
    const response = await this.request({
      method: 'PUT',
      body: JSON.stringify({ preferences }),
      contentType: 'application/json',
    });
    if (!response.ok) throw new Error(`No se pudo guardar el diseño (${response.status}).`);
    return toDocument(await response.json());
  }

  private request({
    method,
    body,
    contentType,
  }: {
    method: string;
    body?: string;
    contentType?: string;
  }): Promise<Response> {
    const headers: Record<string, string> = {
      accept: 'application/json',
      ...(contentType ? { 'content-type': contentType } : {}),
      ...this.options.headers?.(),
    };
    return (this.options.fetch ?? fetch)(this.options.url, {
      method,
      headers,
      body,
      credentials: 'include',
    });
  }
}
