import { TestBed } from '@angular/core/testing';
import { HttpPresenceTransport } from './http-presence.transport';
import type { PresenceEvent } from './presence.types';

const snapshot = (status: string) => new Response(JSON.stringify({ self: 'me', remainingSeconds: null, users: [{ userId: 'me', status }] }));

describe('HttpPresenceTransport', () => {
  const create = () => {
    TestBed.configureTestingModule({ providers: [HttpPresenceTransport] });
    return TestBed.inject(HttpPresenceTransport);
  };
  const bodies = (fetcher: ReturnType<typeof vi.fn>) => fetcher.mock.calls.map((call) => JSON.parse((call[1] as RequestInit).body as string));

  afterEach(() => {
    vi.useRealTimers();
    vi.unstubAllGlobals();
  });

  it('resumes on connecting, beats while open and stops beating on leaving', async () => {
    vi.useFakeTimers();
    const fetcher = vi.fn(async () => snapshot('online'));
    vi.stubGlobal('fetch', fetcher);
    const transport = create();
    const events: PresenceEvent[] = [];
    transport.connect((event) => events.push(event));
    await vi.advanceTimersByTimeAsync(0);
    expect(events.map((event) => event.type)).toEqual(['welcome', 'snapshot']);
    expect(bodies(fetcher)).toEqual([{ resume: true }]);
    await vi.advanceTimersByTimeAsync(30_000);
    expect(bodies(fetcher).slice(1)).toEqual([{}]);
    transport.disconnect();
    await vi.advanceTimersByTimeAsync(90_000);
    expect(fetcher).toHaveBeenCalledTimes(2);
  });

  it('sends a change, and ignores an older answer that arrives after it', async () => {
    let release!: (response: Response) => void;
    const fetcher = vi.fn().mockReturnValueOnce(new Promise<Response>((resolve) => (release = resolve))).mockResolvedValueOnce(snapshot('busy'));
    vi.stubGlobal('fetch', fetcher);
    const transport = create();
    const events: PresenceEvent[] = [];
    transport.connect((event) => events.push(event));
    transport.send({ status: 'busy', durationMinutes: 15 });
    await new Promise((resolve) => setTimeout(resolve));
    release(snapshot('online'));
    await new Promise((resolve) => setTimeout(resolve));
    expect(bodies(fetcher)[1]).toEqual({ status: 'busy', auto: false, durationMinutes: 15 });
    expect(events.filter((event) => event.type === 'snapshot')).toEqual([{ type: 'snapshot', users: [{ userId: 'me', status: 'busy' }] }]);
    transport.disconnect();
  });

  it('leaves the moment the page is closed, and takes its place back if the page is shown again', async () => {
    const fetcher = vi.fn(async () => snapshot('online'));
    vi.stubGlobal('fetch', fetcher);
    const transport = create();
    transport.connect(() => undefined);
    window.dispatchEvent(new PageTransitionEvent('pagehide'));
    expect(bodies(fetcher).at(-1)).toEqual({ leave: true });
    expect((fetcher.mock.calls.at(-1)! as unknown[])[1]).toMatchObject({ keepalive: true });
    window.dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true }));
    expect(bodies(fetcher).at(-1)).toEqual({ resume: true });
    transport.disconnect();
    const calls = fetcher.mock.calls.length;
    window.dispatchEvent(new PageTransitionEvent('pagehide'));
    expect(fetcher).toHaveBeenCalledTimes(calls);
  });

  it('sends one change after the other, so they arrive in the order they were made', async () => {
    let release!: (response: Response) => void;
    const fetcher = vi.fn().mockResolvedValueOnce(snapshot('online')).mockReturnValueOnce(new Promise<Response>((resolve) => (release = resolve))).mockImplementation(async () => snapshot('away'));
    vi.stubGlobal('fetch', fetcher);
    const transport = create();
    transport.connect(() => undefined);
    transport.send({ status: 'online' });
    transport.send({ status: 'away', auto: true });
    await new Promise((resolve) => setTimeout(resolve));
    expect(fetcher).toHaveBeenCalledTimes(2);
    release(snapshot('online'));
    await new Promise((resolve) => setTimeout(resolve));
    expect(bodies(fetcher).slice(1).map((body) => body.status)).toEqual(['online', 'away']);
    transport.disconnect();
  });

  it('passes along what the person chose', async () => {
    vi.stubGlobal('fetch', vi.fn(async () => new Response(JSON.stringify({ self: 'me', remainingSeconds: null, chosen: 'online', users: [{ userId: 'me', status: 'away' }] }))));
    const transport = create();
    const events: PresenceEvent[] = [];
    transport.connect((event) => events.push(event));
    await vi.waitFor(() => expect(events.at(-1)).toEqual({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'online' }));
    transport.disconnect();
  });
});
