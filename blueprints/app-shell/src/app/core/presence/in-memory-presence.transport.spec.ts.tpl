import { InMemoryPresenceTransport } from './in-memory-presence.transport';
import type { PresenceEvent } from './presence.types';

describe('InMemoryPresenceTransport', () => {
  let events: PresenceEvent[];
  const listener = (event: PresenceEvent): void => {
    events.push(event);
  };
  const flush = (): Promise<void> => new Promise((resolve) => setTimeout(resolve, 0));

  beforeEach(() => {
    events = [];
  });

  it('da la bienvenida al cliente y envía la foto inicial, como un servidor al conectarse', async () => {
    const transport = new InMemoryPresenceTransport({
      userId: 'u1',
      peers: [{ userId: 'u2', status: 'busy' }],
    });
    transport.connect(listener);
    await flush();
    expect(events).toEqual([
      { type: 'welcome', userId: 'u1' },
      {
        type: 'snapshot',
        users: [
          { userId: 'u1', status: 'online' },
          { userId: 'u2', status: 'busy' },
        ],
      },
    ]);
  });

  it('entrega de forma asíncrona, como lo hace un socket', () => {
    const transport = new InMemoryPresenceTransport();
    transport.connect(listener);
    expect(events).toEqual([]);
  });

  it('devuelve cada cambio como actualización, con el tiempo que queda de su duración', async () => {
    const transport = new InMemoryPresenceTransport({ userId: 'u1' });
    transport.connect(listener);
    await flush();
    events.length = 0;

    transport.send({ status: 'busy', auto: false, durationMinutes: 15 });
    transport.send({ status: 'away', auto: true });
    await flush();
    expect(events).toEqual([
      { type: 'update', userId: 'u1', status: 'busy', timerRemainingSeconds: 900 },
      { type: 'update', userId: 'u1', status: 'away' },
    ]);
  });

  it('recuerda el estado mientras la página vive, para que una reconexión lo restaure', async () => {
    const transport = new InMemoryPresenceTransport({ userId: 'u1' });
    transport.connect(listener);
    transport.send({ status: 'invisible' });
    transport.disconnect();
    events.length = 0;

    transport.connect(listener);
    await flush();
    expect(events[1]).toEqual({
      type: 'snapshot',
      users: [{ userId: 'u1', status: 'invisible' }],
    });
  });

  it('no entrega nada tras desconectarse, ni siquiera lo que estaba en camino', async () => {
    const transport = new InMemoryPresenceTransport();
    transport.connect(listener);
    transport.disconnect();
    await flush();
    transport.send({ status: 'busy' });
    await flush();
    expect(events).toEqual([]);
  });

  it('hace de otro usuario para una demostración o una prueba', async () => {
    const transport = new InMemoryPresenceTransport();
    transport.connect(listener);
    await flush();
    events.length = 0;
    transport.simulatePeer('ana', 'away');
    await flush();
    expect(events).toEqual([{ type: 'update', userId: 'ana', status: 'away' }]);
  });
});
