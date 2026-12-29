import { PollingDesignChangeNotifier } from './polling-design-change.notifier';
import type { DesignChange } from './design-change-notifier';

const versionResponse = (version: string): Response => new Response(JSON.stringify({ version }), { status: 200, headers: { 'content-type': 'application/json' } });

describe('PollingDesignChangeNotifier', () => {
  const url = '/api/design-preferences/version';
  let fetchSpy: ReturnType<typeof vi.fn<typeof fetch>>;
  let changes: DesignChange[];
  let notifier: PollingDesignChangeNotifier;
  const listener = (change: DesignChange): void => {
    changes.push(change);
  };

  const hide = (hidden: boolean): void => {
    Object.defineProperty(document, 'hidden', { configurable: true, get: () => hidden });
    document.dispatchEvent(new Event('visibilitychange'));
  };

  beforeEach(() => {
    vi.useFakeTimers();
    changes = [];
    fetchSpy = vi.fn<typeof fetch>().mockImplementation(async () => versionResponse('v2'));
    notifier = new PollingDesignChangeNotifier({ url, intervalMs: 60_000, minGapMs: 10_000, fetch: fetchSpy });
  });

  afterEach(() => {
    notifier.disconnect();
    hide(false);
    vi.useRealTimers();
  });

  it('pide la versión del diseño cada minuto y la informa', async () => {
    notifier.connect(listener);
    expect(fetchSpy).not.toHaveBeenCalled();
    await vi.advanceTimersByTimeAsync(60_000);
    expect(fetchSpy).toHaveBeenCalledTimes(1);
    expect(fetchSpy.mock.calls[0][0]).toBe(url);
    expect(changes).toEqual([{ version: 'v2' }]);
    await vi.advanceTimersByTimeAsync(60_000);
    expect(fetchSpy).toHaveBeenCalledTimes(2);
  });

  it('envía las cabeceras del proyecto', async () => {
    notifier = new PollingDesignChangeNotifier({ url, fetch: fetchSpy, headers: () => ({ authorization: 'Bearer token' }) });
    notifier.connect(listener);
    await vi.advanceTimersByTimeAsync(60_000);
    expect(new Headers(fetchSpy.mock.calls[0][1]?.headers).get('authorization')).toBe('Bearer token');
  });

  it('vuelve a comprobar cuando la pestaña regresa pasado un rato, no justo después de una comprobación', async () => {
    notifier.connect(listener);
    hide(true);
    await vi.advanceTimersByTimeAsync(30_000);
    hide(false);
    await vi.advanceTimersByTimeAsync(0);
    expect(fetchSpy).toHaveBeenCalledTimes(1);
    hide(true);
    await vi.advanceTimersByTimeAsync(5_000);
    hide(false);
    await vi.advanceTimersByTimeAsync(0);
    expect(fetchSpy).toHaveBeenCalledTimes(1);
  });

  it('no pregunta mientras la pestaña está oculta', async () => {
    notifier.connect(listener);
    hide(true);
    await vi.advanceTimersByTimeAsync(120_000);
    expect(fetchSpy).not.toHaveBeenCalled();
  });

  it('ignora un fallo y una respuesta sin versión, y continúa', async () => {
    fetchSpy.mockRejectedValueOnce(new Error('offline')).mockResolvedValueOnce(new Response('{}', { status: 200 })).mockResolvedValueOnce(new Response(null, { status: 500 }));
    notifier.connect(listener);
    await vi.advanceTimersByTimeAsync(180_000);
    expect(changes).toEqual([]);
    await vi.advanceTimersByTimeAsync(60_000);
    expect(changes).toEqual([{ version: 'v2' }]);
  });

  it('deja de preguntar cuando se desconecta', async () => {
    notifier.connect(listener);
    notifier.disconnect();
    await vi.advanceTimersByTimeAsync(120_000);
    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
