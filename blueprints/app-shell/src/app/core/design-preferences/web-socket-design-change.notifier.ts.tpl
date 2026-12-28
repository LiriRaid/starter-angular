import { fetchDesignVersion, parseDesignChange, type DesignChange, type DesignChangeNotifier } from './design-change-notifier';

export interface WebSocketDesignChangeOptions {
  /**
   * La dirección del servidor, por ejemplo `wss://api.example.com/design`. Una función se llama en cada conexión,
   * para que pueda añadir un token nuevo.
   */
  readonly url: string | (() => string | Promise<string>);
  /**
   * El endpoint que responde `{ "version": "…" }`. Un canal no repite lo que un cliente se perdió mientras estaba
   * desconectado (pub/sub de Redis no lo hace), así que tras cada reconexión el notificador pide la versión una vez.
   */
  readonly versionUrl?: string;
  readonly headers?: () => Record<string, string>;
  /** Reconexión con espera exponencial; `false` deja el socket cerrado tras un fallo. */
  readonly reconnect?: false | { readonly minDelayMs?: number; readonly maxDelayMs?: number };
  /** Crea el socket; para las pruebas, o para usar otra implementación. */
  readonly socketFactory?: (url: string) => WebSocket;
  /** Reemplaza a `fetch`; para las pruebas. */
  readonly fetch?: typeof fetch;
}

/**
 * Avisos en tiempo real sobre un WebSocket nativo: el servidor envía `{ "type": "design-changed", "version": "…" }` a cada
 * conexión cuando el administrador guarda (docs/design-preferences.md lo muestra alimentado por pub/sub de Redis). Se reconecta
 * itself.
 */
export class WebSocketDesignChangeNotifier implements DesignChangeNotifier {
  private listener: ((change: DesignChange) => void) | null = null;
  private socket: WebSocket | null = null;
  private retryTimer: ReturnType<typeof setTimeout> | null = null;
  private attempts = 0;
  private reconnecting = false;
  private closed = true;

  constructor(private readonly options: WebSocketDesignChangeOptions) {}

  connect(listener: (change: DesignChange) => void): void {
    this.listener = listener;
    this.closed = false;
    void this.open();
  }

  disconnect(): void {
    this.closed = true;
    this.listener = null;
    if (this.retryTimer !== null) clearTimeout(this.retryTimer);
    this.retryTimer = null;
    const socket = this.socket;
    this.socket = null;
    socket?.close();
  }

  private async open(): Promise<void> {
    if (this.closed || this.socket !== null) return;
    let url: string;
    try {
      url = typeof this.options.url === 'string' ? this.options.url : await this.options.url();
    } catch {
      this.scheduleReconnect();
      return;
    }
    if (this.closed || this.socket !== null) return;

    let socket: WebSocket;
    try {
      socket = (this.options.socketFactory ?? ((address) => new WebSocket(address)))(url);
    } catch {
      this.scheduleReconnect();
      return;
    }
    this.socket = socket;
    socket.onopen = () => {
      this.attempts = 0;
      if (this.reconnecting) void this.catchUp();
    };
    socket.onmessage = (message) => {
      const change = parseDesignChange(message.data);
      if (change !== null) this.listener?.(change);
    };
    socket.onclose = () => {
      if (this.socket !== socket) return;
      this.socket = null;
      this.scheduleReconnect();
    };
  }

  private async catchUp(): Promise<void> {
    const { versionUrl } = this.options;
    if (!versionUrl) return;
    const version = await fetchDesignVersion(versionUrl, this.options);
    if (version !== null) this.listener?.({ version });
  }

  private scheduleReconnect(): void {
    const { reconnect } = this.options;
    if (this.closed || reconnect === false) return;
    const min = reconnect?.minDelayMs ?? 1_000;
    const max = reconnect?.maxDelayMs ?? 30_000;
    const delay = Math.min(max, min * 2 ** this.attempts);
    this.attempts += 1;
    this.reconnecting = true;
    this.retryTimer = setTimeout(() => {
      this.retryTimer = null;
      void this.open();
    }, delay);
  }
}
