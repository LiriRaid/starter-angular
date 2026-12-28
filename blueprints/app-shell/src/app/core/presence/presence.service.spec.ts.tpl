import { TestBed } from '@angular/core/testing';
import { PresenceService } from './presence.service';
import { PRESENCE_TRANSPORT, type PresenceTransport } from './presence.transport';
import type { PresenceChange, PresenceEvent } from './presence.types';

const MINUTE = 60 * 1000;

/** A transport that records what the service sends and lets the spec play the server. */
class FakeTransport implements PresenceTransport {
  listener: ((event: PresenceEvent) => void) | null = null;
  sent: PresenceChange[] = [];
  disconnected = 0;

  connect(listener: (event: PresenceEvent) => void): void {
    this.listener = listener;
  }
  send(change: PresenceChange): void {
    this.sent.push(change);
  }
  disconnect(): void {
    this.listener = null;
    this.disconnected += 1;
  }
  emit(event: PresenceEvent): void {
    this.listener?.(event);
  }
}

describe('PresenceService', () => {
  let transport: FakeTransport;
  let service: PresenceService;

  beforeEach(() => {
    vi.useFakeTimers();
    vi.spyOn(document, 'hasFocus').mockReturnValue(true);
    transport = new FakeTransport();
    TestBed.configureTestingModule({
      providers: [{ provide: PRESENCE_TRANSPORT, useValue: transport }],
    });
    service = TestBed.inject(PresenceService);
    service.start();
    transport.emit({ type: 'welcome', userId: 'me' });
  });

  afterEach(() => {
    service.stop();
    vi.useRealTimers();
    vi.restoreAllMocks();
  });

  describe('connection', () => {
    it('connects once and starts online', () => {
      service.start();
      expect(transport.listener).not.toBeNull();
      expect(service.status()).toBe('online');
      expect(service.selfId()).toBe('me');
    });

    it('keeps the status of every user the server sends in the snapshot', () => {
      transport.emit({
        type: 'snapshot',
        users: [
          { userId: 'me', status: 'online' },
          { userId: 'ana', status: 'busy' },
        ],
      });
      expect(service.users().get('ana')).toBe('busy');
      expect(service.users().size).toBe(2);
    });

    it('follows the updates of the others and takes its own from the server', () => {
      transport.emit({ type: 'update', userId: 'ana', status: 'away' });
      expect(service.users().get('ana')).toBe('away');
      expect(service.status()).toBe('online');

      transport.emit({ type: 'update', userId: 'me', status: 'busy', timerRemainingSeconds: 900 });
      expect(service.status()).toBe('busy');
      expect(service.durationLabel()).toBe('15:00');
    });

    it('restores the status the server kept for this user when it connects', () => {
      transport.emit({
        type: 'snapshot',
        users: [{ userId: 'me', status: 'invisible' }],
        timerRemainingSeconds: 3600,
      });
      expect(service.status()).toBe('invisible');
      expect(service.durationLabel()).toBe('1:00:00');
    });

    it('disconnects and forgets what it knew when it stops', () => {
      transport.emit({ type: 'update', userId: 'ana', status: 'busy' });
      service.stop();
      expect(transport.disconnected).toBe(1);
      expect(service.users().size).toBe(0);
      expect(service.selfId()).toBeNull();
      vi.advanceTimersByTime(10 * MINUTE);
      expect(transport.sent).toEqual([]);
    });
  });

  describe('manual status', () => {
    it('shows the status at once and tells the server', () => {
      service.setManualStatus('busy');
      expect(service.status()).toBe('busy');
      expect(transport.sent).toEqual([{ status: 'busy', auto: false }]);
    });

    it('sends the duration, counts it down and goes back online when it ends', () => {
      service.setManualStatus('busy', 15);
      expect(transport.sent[0]).toEqual({ status: 'busy', auto: false, durationMinutes: 15 });
      expect(service.durationLabel()).toBe('15:00');
      vi.advanceTimersByTime(1000);
      expect(service.durationLabel()).toBe('14:59');

      for (let minute = 0; minute < 15; minute++) {
        vi.advanceTimersByTime(MINUTE);
        document.dispatchEvent(new Event('keydown'));
      }
      expect(service.status()).toBe('online');
      expect(service.durationLabel()).toBeNull();
      expect(transport.sent.at(-1)).toEqual({ status: 'online', auto: false });
    });

    it.each([
      [15, '15:00'],
      [60, '1:00:00'],
      [480, '8:00:00'],
      [1440, '1 d 0 h'],
      [4320, '3 d 0 h'],
    ])('shows what is left of %i minutes as %s', (minutes, label) => {
      service.setManualStatus('away', minutes);
      expect(service.durationLabel()).toBe(label);
    });

    it('keeps a manual status that has no end until it is changed', () => {
      service.setManualStatus('invisible');
      vi.advanceTimersByTime(60 * MINUTE);
      expect(service.status()).toBe('invisible');
      expect(service.durationLabel()).toBeNull();
    });
  });

  describe('automatic away', () => {
    it('moves an online user to away after fifteen minutes without activity, marked as automatic', () => {
      vi.advanceTimersByTime(14 * MINUTE);
      expect(service.status()).toBe('online');
      vi.advanceTimersByTime(MINUTE);
      expect(service.status()).toBe('away');
      expect(transport.sent).toEqual([{ status: 'away', auto: true }]);
    });

    it('moves a busy user to away too, and brings busy back keeping its duration', () => {
      service.setManualStatus('busy', 60);
      transport.sent.length = 0;
      vi.advanceTimersByTime(15 * MINUTE);
      expect(service.status()).toBe('away');
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('busy');
      expect(service.durationLabel()).toBe('45:00');
      expect(transport.sent).toEqual([{ status: 'away', auto: true }, { status: 'busy', auto: true }]);
    });

    it('does not move the user while there is activity', () => {
      for (let step = 0; step < 4; step++) {
        vi.advanceTimersByTime(10 * MINUTE);
        document.dispatchEvent(new Event('keydown'));
      }
      expect(service.status()).toBe('online');
      expect(transport.sent).toEqual([]);
    });

    it('brings the user back online with the next interaction', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('online');
      expect(transport.sent.at(-1)).toEqual({ status: 'online', auto: true });
    });

    it('does not count what happens while the window is not the one in use', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      vi.spyOn(document, 'hasFocus').mockReturnValue(false);
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('away');
    });

    it('does not count a mouse event that did not move the pointer', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      document.dispatchEvent(new MouseEvent('mousemove', { screenX: 10, screenY: 10 }));
      vi.advanceTimersByTime(2000);
      document.dispatchEvent(new MouseEvent('mousemove', { screenX: 10, screenY: 10 }));
      expect(service.status()).toBe('away');
      vi.advanceTimersByTime(2000);
      document.dispatchEvent(new MouseEvent('mousemove', { screenX: 40, screenY: 10 }));
      expect(service.status()).toBe('online');
    });

    it('does not undo the automatic away with the echo of the server', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      transport.emit({ type: 'update', userId: 'me', status: 'away' });
      expect(service.status()).toBe('away');
      expect(transport.sent).toHaveLength(1);
    });

    it('treats an away the server says nobody chose as automatic: the next activity takes it back', () => {
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'online' });
      expect(service.status()).toBe('away');
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('online');
      expect(transport.sent).toEqual([{ status: 'online', auto: true }]);
    });

    it('leaves a chosen away alone', () => {
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'away' });
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('away');
      expect(transport.sent).toEqual([]);
    });

    it('leaves a manual invisible alone', () => {
      service.setManualStatus('invisible');
      transport.sent.length = 0;
      vi.advanceTimersByTime(30 * MINUTE);
      expect(service.status()).toBe('invisible');
      expect(transport.sent).toEqual([]);
    });

    it('does not bring a manual away back on its own, only the user can', () => {
      service.setManualStatus('away');
      document.dispatchEvent(new Event('click'));
      expect(service.status()).toBe('away');
    });

    // El transporte entrega una foto cada 30 s: no es actividad, y no puede reiniciar el reloj.
    it.each(['online', 'busy'] as const)('goes away after fifteen minutes even while the server keeps saying %s', (status) => {
      for (let beat = 0; beat < 30; beat++) {
        transport.emit({ type: 'snapshot', users: [{ userId: 'me', status }], chosenStatus: status });
        vi.advanceTimersByTime(MINUTE / 2);
      }
      expect(service.status()).toBe('away');
      expect(transport.sent).toEqual([{ status: 'away', auto: true }]);
    });

    it.each(['busy', 'invisible', 'away'] as const)('takes %s chosen on another device while this tab was away', (status) => {
      vi.advanceTimersByTime(15 * MINUTE);
      transport.sent.length = 0;
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status }], chosenStatus: status });
      expect(service.status()).toBe(status);
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe(status);
      expect(transport.sent).toEqual([]);
    });

    it('comes back to what was chosen elsewhere while still away', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'busy' });
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('busy');
      expect(transport.sent.at(-1)).toEqual({ status: 'busy', auto: true });
    });

    it('counts the activity of another tab of the same person', async () => {
      vi.useRealTimers();
      service.stop();
      service.start();
      transport.emit({ type: 'welcome', userId: 'me' });
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'online' });
      const other = new BroadcastChannel('presence-activity');
      other.postMessage(null);
      await vi.waitFor(() => expect(service.status()).toBe('online'));
      other.close();
    });
  });

  describe('syncFromServer', () => {
    it('takes the status without sending anything back', () => {
      service.syncFromServer('busy', 3600);
      expect(service.status()).toBe('busy');
      expect(service.durationLabel()).toBe('1:00:00');
      expect(transport.sent).toEqual([]);
    });

    it('goes back online when the duration the server gave runs out', () => {
      service.syncFromServer('busy', 60);
      vi.advanceTimersByTime(60 * 1000);
      expect(service.status()).toBe('online');
    });
  });

describe('PresenceService duration label', () => {
  it('shows the seconds the server says are left', () => {
    const service = TestBed.inject(PresenceService);
    service.syncFromServer('busy', 3599);
    expect(service.durationLabel()).toBe('59:59');
    service.syncFromServer('busy', 3 * 24 * 3600 - 2);
    expect(service.durationLabel()).toBe('2 d 23 h');
    service.stop();
  });
});
});
