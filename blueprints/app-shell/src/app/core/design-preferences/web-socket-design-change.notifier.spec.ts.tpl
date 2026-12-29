import type { DesignChange } from './design-change-notifier';
import { WebSocketDesignChangeNotifier } from './web-socket-design-change.notifier';

/** La parte de un socket que usa el notificador, manejada por la prueba como lo haría el servidor. */
class FakeSocket {
  static instances: FakeSocket[] = [];
  readyState = 0;
  onopen: (() => void) | null = null;
  onmessage: ((message: { data: unknown }) => void) | null = null;
  onclose: (() => void) | null = null;

  constructor(readonly url: string) {
    FakeSocket.instances.push(this);
  }

  close(): void {
    this.readyState = 3;
    this.onclose?.();
  }
  open(): void {
    this.readyState = 1;
    this.onopen?.();
  }
  receive(data: unknown): void {
    this.onmessage?.({ data });
  }
  drop(): void {
    this.readyState = 3;
    this.onclose?.();
  }
}

const factory = (url: string): WebSocket => new FakeSocket(url) as unknown as WebSocket;

describe('WebSocketDesignChangeNotifier', () => {
  let changes: DesignChange[];
  let fetchSpy: ReturnType<typeof vi.fn<typeof fetch>>;
  const listener = (change: DesignChange): void => {
    changes.push(change);
  };
  const last = (): FakeSocket => FakeSocket.instances.at(-1) as FakeSocket;

  const create = (options: Partial<ConstructorParameters<typeof WebSocketDesignChangeNotifier>[0]> = {}) => new WebSocketDesignChangeNotifier({ url: 'wss://api.example.com/design', socketFactory: factory, fetch: fetchSpy, ...options });

  beforeEach(() => {
    vi.useFakeTimers();
    FakeSocket.instances = [];
    changes = [];
    fetchSpy = vi.fn<typeof fetch>().mockImplementation(async () => new Response(JSON.stringify({ version: 'v9' }), { status: 200 }));
  });

  afterEach(() => vi.useRealTimers());

  it('abre el socket del servidor cuando se conecta', async () => {
    create().connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    expect(FakeSocket.instances).toHaveLength(1);
    expect(last().url).toBe('wss://api.example.com/design');
  });

  it('informa la versión de un mensaje design-changed', async () => {
    create().connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    last().open();
    last().receive(JSON.stringify({ type: 'design-changed', version: 'v5' }));
    expect(changes).toEqual([{ version: 'v5' }]);
  });

  it('ignora lo que no es un mensaje design-changed', async () => {
    create().connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    last().open();
    for (const data of ['not json', '{"type":"ping"}', '{"type":"design-changed"}', '{"type":"design-changed","version":7}', 42]) last().receive(data);
    expect(changes).toEqual([]);
  });

  it('pide la url en cada conexión, para que pueda llevar un token nuevo', async () => {
    let token = 0;
    create({ url: () => `wss://api.example.com/design?token=${++token}` }).connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    expect(last().url).toContain('token=1');
    last().drop();
    await vi.advanceTimersByTimeAsync(1_000);
    expect(last().url).toContain('token=2');
  });

  it('se reconecta con espera creciente y vuelve a empezar desde el mínimo al conectarse', async () => {
    create().connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    last().drop();
    await vi.advanceTimersByTimeAsync(999);
    expect(FakeSocket.instances).toHaveLength(1);
    await vi.advanceTimersByTimeAsync(1);
    expect(FakeSocket.instances).toHaveLength(2);
    last().drop();
    await vi.advanceTimersByTimeAsync(1_999);
    expect(FakeSocket.instances).toHaveLength(2);
    await vi.advanceTimersByTimeAsync(1);
    expect(FakeSocket.instances).toHaveLength(3);
    last().open();
    last().drop();
    await vi.advanceTimersByTimeAsync(1_000);
    expect(FakeSocket.instances).toHaveLength(4);
  });

  it('comprueba la versión tras reconectarse, porque un canal no repite lo perdido', async () => {
    create({ versionUrl: '/api/design-preferences/version' }).connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    last().open();
    expect(fetchSpy).not.toHaveBeenCalled();
    last().drop();
    await vi.advanceTimersByTimeAsync(1_000);
    last().open();
    await vi.advanceTimersByTimeAsync(0);
    expect(fetchSpy.mock.calls[0][0]).toBe('/api/design-preferences/version');
    expect(changes).toEqual([{ version: 'v9' }]);
  });

  it('no se reconecta cuando se le indica que no, ni después de desconectarse', async () => {
    create({ reconnect: false }).connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    last().drop();
    await vi.advanceTimersByTimeAsync(60_000);
    expect(FakeSocket.instances).toHaveLength(1);

    const notifier = create();
    notifier.connect(listener);
    await vi.advanceTimersByTimeAsync(0);
    notifier.disconnect();
    await vi.advanceTimersByTimeAsync(60_000);
    expect(FakeSocket.instances).toHaveLength(2);
  });
});
