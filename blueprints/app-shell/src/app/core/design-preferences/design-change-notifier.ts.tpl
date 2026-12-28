import { InjectionToken } from '@angular/core';

/** La plataforma tiene un diseño nuevo: la `version` del documento que se guardó. */
export interface DesignChange {
  readonly version: string;
}

/**
 * Cómo se enteran los usuarios que están usando la aplicación de que el administrador guardó otro diseño. Solo
 * informa la nueva `version`: la estructura la compara con la que aplicó y, cuando difiere, ofrece recargar
 * la página. Nada se aplica solo. Impleméntalo con lo que tenga tu plataforma (un WebSocket alimentado por un canal de
 * Redis, un sondeo del documento, server-sent events); `docs/design-preferences.md` muestra dos.
 */
export interface DesignChangeNotifier {
  /** Empieza a escuchar; llama a `listener` con cada cambio, lo haya hecho quien lo haya hecho. */
  connect(listener: (change: DesignChange) => void): void;
  disconnect(): void;
}

/** El mensaje que empuja el servidor: `{ "type": "design-changed", "version": "…" }`. Lo demás se ignora. */
export const parseDesignChange = (data: unknown): DesignChange | null => {
  try {
    const message: unknown = typeof data === 'string' ? JSON.parse(data) : null;
    const { type, version } = (message ?? {}) as Record<string, unknown>;
    return type === 'design-changed' && typeof version === 'string' ? { version } : null;
  } catch {
    return null;
  }
};

/** Pide a `url` (`GET { "version": "…" }`) la versión del diseño; `null` cuando no se puede saber. */
export const fetchDesignVersion = async (url: string, options: { readonly fetch?: typeof fetch; readonly headers?: () => Record<string, string> } = {}): Promise<string | null> => {
  try {
    const response = await (options.fetch ?? fetch)(url, { headers: { accept: 'application/json', ...options.headers?.() }, credentials: 'include' });
    if (!response.ok) return null;
    const { version } = (await response.json()) as { version?: unknown };
    return typeof version === 'string' ? version : null;
  } catch {
    return null;
  }
};

/** Por defecto no avisa a nadie: los usuarios ven el diseño nuevo al recargar la página. */
export const DESIGN_CHANGE_NOTIFIER = new InjectionToken<DesignChangeNotifier>('DESIGN_CHANGE_NOTIFIER', {
  providedIn: 'root',
  factory: () => ({ connect: () => undefined, disconnect: () => undefined }),
});
