import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';

import { SessionService } from '@core/session/session.service';
import type { OpenSession } from '@core/session/session.source';
import { SessionTakeover, openedAgo } from './session-takeover';

const SESSIONS: readonly OpenSession[] = [
  { device: 'Chrome · Windows', mobile: false, openedAt: new Date(Date.now() - 2 * 3600_000).toISOString() },
  { device: 'Safari · iPhone', mobile: true, openedAt: new Date(Date.now() - 3 * 86_400_000).toISOString() },
];
const settle = () => new Promise((resolve) => setTimeout(resolve));
const button = (label: string) => Array.from(document.body.querySelectorAll('button')).find((item) => item.textContent?.trim() === label) as HTMLButtonElement;

describe('SessionTakeover', () => {
  const session = { openSessions: vi.fn(), takeOver: vi.fn(async () => true), signOut: vi.fn(async () => true) };

  async function open(sessions: readonly OpenSession[] | null) {
    session.openSessions.mockResolvedValueOnce(sessions);
    TestBed.configureTestingModule({ providers: [provideRouter([]), { provide: SessionService, useValue: session }] });
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    const fixture = TestBed.createComponent(SessionTakeover);
    const closed = vi.fn();
    fixture.componentInstance.closed.subscribe(closed);
    fixture.detectChanges();
    await settle();
    await fixture.whenStable();
    return { fixture, navigate, closed };
  }

  beforeEach(() => vi.clearAllMocks());

  it('lists the open sessions and closes nothing until asked', async () => {
    const { navigate } = await open(SESSIONS);
    const text = document.body.textContent ?? '';
    expect(text).toContain('Ya tienes sesiones abiertas');
    expect(text).toContain('Chrome · Windows');
    expect(text).toContain('Abierta hace 2 horas');
    expect(session.takeOver).not.toHaveBeenCalled();
    expect(navigate).not.toHaveBeenCalled();
  });

  it('takes over and goes to the start', async () => {
    const { navigate } = await open(SESSIONS.slice(0, 1));
    button('Cerrar y entrar aquí').click();
    await settle();
    expect(session.takeOver).toHaveBeenCalled();
    expect(navigate).toHaveBeenCalledWith('/home');
  });

  it('goes straight in when there is nothing left to decide', async () => {
    const { navigate } = await open(null);
    expect(navigate).toHaveBeenCalledWith('/home');
  });

  it('cancels by signing out here and leaving the other session as it was', async () => {
    const { navigate, closed } = await open(SESSIONS);
    button('Cancelar').click();
    await settle();
    expect(session.signOut).toHaveBeenCalled();
    expect(navigate).toHaveBeenCalledWith('/login', { replaceUrl: true });
    expect(closed).toHaveBeenCalledWith('');
  });

  it('tells how long ago a session was opened', () => {
    expect(openedAgo(new Date().toISOString())).toBe('hace un momento');
    expect(openedAgo(new Date(Date.now() - 5 * 60_000).toISOString())).toBe('hace 5 minutos');
  });
});
