import { TestBed } from '@angular/core/testing';
import { PresenceService } from './presence.service';
import { PRESENCE_TRANSPORT, type PresenceTransport } from './presence.transport';
import type { PresenceChange, PresenceEvent } from './presence.types';

const MINUTE = 60 * 1000;

/** Un transporte que registra lo que envía el servicio y deja que la prueba haga de servidor. */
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
    it('se conecta una vez y arranca en línea', () => {
      service.start();
      expect(transport.listener).not.toBeNull();
      expect(service.status()).toBe('online');
      expect(service.selfId()).toBe('me');
    });

    it('guarda el estado de cada usuario que el servidor envía en la foto inicial', () => {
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

    it('sigue las actualizaciones de los demás y toma la suya del servidor', () => {
      transport.emit({ type: 'update', userId: 'ana', status: 'away' });
      expect(service.users().get('ana')).toBe('away');
      expect(service.status()).toBe('online');

      transport.emit({ type: 'update', userId: 'me', status: 'busy', timerRemainingSeconds: 900 });
      expect(service.status()).toBe('busy');
      expect(service.durationLabel()).toBe('15:00');
    });

    it('restaura al conectarse el estado que el servidor guardó para este usuario', () => {
      transport.emit({
        type: 'snapshot',
        users: [{ userId: 'me', status: 'invisible' }],
        timerRemainingSeconds: 3600,
      });
      expect(service.status()).toBe('invisible');
      expect(service.durationLabel()).toBe('1:00:00');
    });

    it('se desconecta y olvida lo que sabía cuando se detiene', () => {
      transport.emit({ type: 'update', userId: 'ana', status: 'busy' });
      service.stop();
      expect(transport.disconnected).toBe(1);
      expect(service.users().size).toBe(0);
      expect(service.selfId()).toBeNull();
      vi.advanceTimersByTime(10 * MINUTE);
      expect(transport.sent).toEqual([]);
    });
  });

  describe('estado manual', () => {
    it('muestra el estado al instante y se lo dice al servidor', () => {
      service.setManualStatus('busy');
      expect(service.status()).toBe('busy');
      expect(transport.sent).toEqual([{ status: 'busy', auto: false }]);
    });

    it('envía la duración, la cuenta atrás y vuelve a en línea cuando termina', () => {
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
    ])('muestra lo que queda de %i minutos como %s', (minutes, label) => {
      service.setManualStatus('away', minutes);
      expect(service.durationLabel()).toBe(label);
    });

    it('conserva un estado manual sin fin hasta que se cambie', () => {
      service.setManualStatus('invisible');
      vi.advanceTimersByTime(60 * MINUTE);
      expect(service.status()).toBe('invisible');
      expect(service.durationLabel()).toBeNull();
    });
  });

  describe('ausente automático', () => {
    it('pasa a ausente a un usuario en línea tras quince minutos sin actividad, marcado como automático', () => {
      vi.advanceTimersByTime(14 * MINUTE);
      expect(service.status()).toBe('online');
      vi.advanceTimersByTime(MINUTE);
      expect(service.status()).toBe('away');
      expect(transport.sent).toEqual([{ status: 'away', auto: true }]);
    });

    it('pasa también a ausente a un usuario ocupado, y le devuelve ocupado conservando su duración', () => {
      service.setManualStatus('busy', 60);
      transport.sent.length = 0;
      vi.advanceTimersByTime(15 * MINUTE);
      expect(service.status()).toBe('away');
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('busy');
      expect(service.durationLabel()).toBe('45:00');
      expect(transport.sent).toEqual([{ status: 'away', auto: true }, { status: 'busy', auto: true }]);
    });

    it('no mueve al usuario mientras hay actividad', () => {
      for (let step = 0; step < 4; step++) {
        vi.advanceTimersByTime(10 * MINUTE);
        document.dispatchEvent(new Event('keydown'));
      }
      expect(service.status()).toBe('online');
      expect(transport.sent).toEqual([]);
    });

    it('devuelve al usuario a en línea con la siguiente interacción', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('online');
      expect(transport.sent.at(-1)).toEqual({ status: 'online', auto: true });
    });

    it('no cuenta lo que ocurre mientras la ventana no es la que está en uso', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      vi.spyOn(document, 'hasFocus').mockReturnValue(false);
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('away');
    });

    it('no cuenta un evento de ratón que no movió el puntero', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      document.dispatchEvent(new MouseEvent('mousemove', { screenX: 10, screenY: 10 }));
      vi.advanceTimersByTime(2000);
      document.dispatchEvent(new MouseEvent('mousemove', { screenX: 10, screenY: 10 }));
      expect(service.status()).toBe('away');
      vi.advanceTimersByTime(2000);
      document.dispatchEvent(new MouseEvent('mousemove', { screenX: 40, screenY: 10 }));
      expect(service.status()).toBe('online');
    });

    it('no deshace el ausente automático con el eco del servidor', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      transport.emit({ type: 'update', userId: 'me', status: 'away' });
      expect(service.status()).toBe('away');
      expect(transport.sent).toHaveLength(1);
    });

    it('trata como automático un ausente que el servidor dice que nadie eligió: la siguiente actividad lo quita', () => {
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'online' });
      expect(service.status()).toBe('away');
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('online');
      expect(transport.sent).toEqual([{ status: 'online', auto: true }]);
    });

    it('deja en paz un ausente elegido', () => {
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'away' });
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('away');
      expect(transport.sent).toEqual([]);
    });

    it('deja en paz un invisible manual', () => {
      service.setManualStatus('invisible');
      transport.sent.length = 0;
      vi.advanceTimersByTime(30 * MINUTE);
      expect(service.status()).toBe('invisible');
      expect(transport.sent).toEqual([]);
    });

    it('no quita por su cuenta un ausente manual, solo el usuario puede', () => {
      service.setManualStatus('away');
      document.dispatchEvent(new Event('click'));
      expect(service.status()).toBe('away');
    });

    // El transporte entrega una foto cada 30 s: no es actividad, y no puede reiniciar el reloj.
    it.each(['online', 'busy'] as const)('pasa a ausente tras quince minutos aunque el servidor siga diciendo %s', (status) => {
      for (let beat = 0; beat < 30; beat++) {
        transport.emit({ type: 'snapshot', users: [{ userId: 'me', status }], chosenStatus: status });
        vi.advanceTimersByTime(MINUTE / 2);
      }
      expect(service.status()).toBe('away');
      expect(transport.sent).toEqual([{ status: 'away', auto: true }]);
    });

    it.each(['busy', 'invisible', 'away'] as const)('toma %s elegido en otro dispositivo mientras esta pestaña estaba ausente', (status) => {
      vi.advanceTimersByTime(15 * MINUTE);
      transport.sent.length = 0;
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status }], chosenStatus: status });
      expect(service.status()).toBe(status);
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe(status);
      expect(transport.sent).toEqual([]);
    });

    it('vuelve a lo que se eligió en otro sitio mientras seguía ausente', () => {
      vi.advanceTimersByTime(15 * MINUTE);
      transport.emit({ type: 'snapshot', users: [{ userId: 'me', status: 'away' }], chosenStatus: 'busy' });
      document.dispatchEvent(new Event('keydown'));
      expect(service.status()).toBe('busy');
      expect(transport.sent.at(-1)).toEqual({ status: 'busy', auto: true });
    });

    it('cuenta la actividad de otra pestaña de la misma persona', async () => {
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
    it('toma el estado sin devolver nada', () => {
      service.syncFromServer('busy', 3600);
      expect(service.status()).toBe('busy');
      expect(service.durationLabel()).toBe('1:00:00');
      expect(transport.sent).toEqual([]);
    });

    it('vuelve a en línea cuando se agota la duración que dio el servidor', () => {
      service.syncFromServer('busy', 60);
      vi.advanceTimersByTime(60 * 1000);
      expect(service.status()).toBe('online');
    });
  });

describe('etiqueta de duración de PresenceService', () => {
  it('muestra los segundos que el servidor dice que quedan', () => {
    const service = TestBed.inject(PresenceService);
    service.syncFromServer('busy', 3599);
    expect(service.durationLabel()).toBe('59:59');
    service.syncFromServer('busy', 3 * 24 * 3600 - 2);
    expect(service.durationLabel()).toBe('2 d 23 h');
    service.stop();
  });
});
});
