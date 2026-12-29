import { TestBed } from '@angular/core/testing';

import { SESSION_LOST } from '@core/http/api-request';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SessionService } from './session.service';
import { SessionSource, type SessionAnswer, type SessionState } from './session.source';

const STATE: SessionState = {
  user: { id: 'u1', name: 'Ana López', email: 'ana@ejemplo.com', avatarUrl: null },
  roles: [{ id: 'r1', name: 'Ventas' }],
  permissions: ['orders.read'],
};

class FakeSource implements SessionSource {
  answer: SessionAnswer = { state: null, problem: null };
  current = vi.fn(async () => this.answer);
  signIn = vi.fn(async () => ({ state: STATE, problem: null }));
  signInWithGoogle = vi.fn(async () => ({ state: STATE, problem: null }));
  openSessions = vi.fn(async () => null);
  takeOver = vi.fn(async () => ({ state: STATE, problem: null }));
  sessions = vi.fn(async () => []);
  closeSession = vi.fn(async () => undefined);
  signOut = vi.fn(async () => true);
}

describe('SessionService', () => {
  let source: FakeSource;
  let session: SessionService;

  beforeEach(() => {
    source = new FakeSource();
    TestBed.configureTestingModule({ providers: [{ provide: SessionSource, useValue: source }] });
    session = TestBed.inject(SessionService);
  });

  it('sabe quién entró y qué puede hacer', async () => {
    source.answer = { state: STATE, problem: null };
    expect(await session.check()).toBe(true);
    expect(session.user()?.name).toBe('Ana López');
    expect(session.hasPermission('orders.read')).toBe(true);
    expect(session.hasPermission('users.manage')).toBe(false);
  });

  it('envía al inicio de sesión con el motivo cuando otro dispositivo tomó la sesión', async () => {
    source.answer = { state: null, problem: 'replaced' };
    expect(await session.check()).toBe(false);
    expect(session.loginUrl()).toBe('/login?error=replaced');
  });

  it('conserva un acceso ya confirmado cuando el servidor no responde', async () => {
    source.answer = { state: STATE, problem: null };
    await session.check();
    source.current.mockRejectedValueOnce(new Error('offline'));
    expect(await session.check()).toBe(true);
  });

  it('inicia sesión y, al cerrarla, borra lo que sabía', async () => {
    expect(await session.signIn({ email: 'ana@ejemplo.com', password: 'x', remember: false })).toBe(true);
    TestBed.inject(SkeletonHintsStore).set({ orders: { items: 3 } });
    expect(await session.signOut()).toBe(true);
    expect(session.signedIn()).toBe(false);
    expect(session.permissions()).toEqual([]);
    expect(TestBed.inject(SkeletonHintsStore).hints()).toEqual({});
  });

  it('vuelve a comprobar cuando una llamada a la API dice que se perdió la sesión', async () => {
    window.dispatchEvent(new Event(SESSION_LOST));
    await Promise.resolve();
    expect(source.current).toHaveBeenCalled();
  });
});
