import { SESSION_LOST, apiRequest } from './api-request';

describe('apiRequest', () => {
  afterEach(() => vi.unstubAllGlobals());

  const respond = (status: number, body?: unknown) =>
    vi.stubGlobal('fetch', vi.fn(async () => new Response(body === undefined ? null : JSON.stringify(body), { status })));

  it('envía el cuerpo como JSON y devuelve lo que responde el servidor', async () => {
    respond(200, { ok: true });
    await expect(apiRequest('/api/things', { method: 'PUT', body: { id: 1 } })).resolves.toEqual({ ok: true });
    const [, init] = vi.mocked(fetch).mock.calls[0]!;
    expect(init?.method).toBe('PUT');
    expect(init?.body).toBe('{"id":1}');
    expect((init?.headers as Record<string, string>)['content-type']).toBe('application/json');
  });

  it('cuenta un fallo con el mensaje de su código, o uno general', async () => {
    respond(409, { error: { code: 'ORDER_CHANGED' } });
    await expect(apiRequest('/api/orders', { messages: { ORDER_CHANGED: 'Ese pedido ya cambió.' } })).rejects.toThrow('Ese pedido ya cambió.');
    respond(500, {});
    await expect(apiRequest('/api/orders')).rejects.toThrow('No se pudo completar. Inténtalo de nuevo.');
  });

  it('cuenta un fallo de red como estado 0', async () => {
    vi.stubGlobal('fetch', vi.fn(async () => Promise.reject(new TypeError('Failed to fetch'))));
    const messages = vi.fn(() => 'Sin conexión.');
    await expect(apiRequest('/api/orders', { messages })).rejects.toThrow('Sin conexión.');
    expect(messages).toHaveBeenCalledWith(0, '');
  });

  it('anuncia que se perdió la sesión ante un 401', async () => {
    respond(401, { error: { code: 'UNAUTHORIZED' } });
    const lost = vi.fn();
    window.addEventListener(SESSION_LOST, lost);
    await expect(apiRequest('/api/orders')).rejects.toThrow();
    window.removeEventListener(SESSION_LOST, lost);
    expect(lost).toHaveBeenCalledTimes(1);
  });

  it('no devuelve nada ante un 204', async () => {
    respond(204);
    await expect(apiRequest('/api/orders', { method: 'DELETE' })).resolves.toBeUndefined();
  });
});
