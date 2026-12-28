import { fetchDesignVersion, type DesignChange, type DesignChangeNotifier } from './design-change-notifier';

export interface PollingDesignChangeOptions {
  /** El endpoint que responde `{ "version": "…" }` con la versión del diseño (ver `docs/design-preferences.md`). */
  readonly url: string;
  /** Tiempo entre comprobaciones. Por defecto: un minuto. */
  readonly intervalMs?: number;
  /** Una pestaña que regresa comprueba de inmediato, salvo que lo haya hecho hace menos de esto. Por defecto: diez segundos. */
  readonly minGapMs?: number;
  readonly headers?: () => Record<string, string>;
  /** Reemplaza a `fetch`; para las pruebas. */
  readonly fetch?: typeof fetch;
}

/**
 * Se entera de un diseño nuevo preguntando al servidor por su versión: cada minuto, y cuando la pestaña vuelve al
 * primer plano. No necesita sockets, solo el endpoint de la versión, y no hace nada mientras la pestaña está oculta.
 */
export class PollingDesignChangeNotifier implements DesignChangeNotifier {
  private listener: ((change: DesignChange) => void) | null = null;
  private timer: ReturnType<typeof setInterval> | null = null;
  private lastCheck = 0;
  private lastVersion: string | null = null;

  constructor(private readonly options: PollingDesignChangeOptions) {}

  connect(listener: (change: DesignChange) => void): void {
    this.disconnect();
    this.listener = listener;
    this.timer = setInterval(() => void this.check(), this.options.intervalMs ?? 60_000);
    document.addEventListener('visibilitychange', this.onVisibilityChange);
  }

  disconnect(): void {
    if (this.timer !== null) clearInterval(this.timer);
    this.timer = null;
    this.listener = null;
    document.removeEventListener('visibilitychange', this.onVisibilityChange);
  }

  private readonly onVisibilityChange = (): void => {
    if (!document.hidden && Date.now() - this.lastCheck >= (this.options.minGapMs ?? 10_000)) void this.check();
  };

  private async check(): Promise<void> {
    if (document.hidden) return;
    this.lastCheck = Date.now();
    const version = await fetchDesignVersion(this.options.url, this.options);
    if (version !== null && version !== this.lastVersion) {
      this.lastVersion = version;
      this.listener?.({ version });
    }
  }
}
