import { TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';
import { SessionSource } from '@core/session/session.source';
import { HttpSessionSource } from '@core/session/http-session.source';
import { openedAgo } from '@shared/sessions/open-session';
import { SessionTakeover } from './session-takeover';

const SESSIONS = [
  { id: 'a1', device: 'Chrome · Windows', mobile: false, openedAt: new Date(Date.now() - 2 * 3600_000).toISOString() },
  { id: 'b2', device: 'Safari · iPhone', mobile: true, openedAt: new Date(Date.now() - 3 * 86_400_000).toISOString() },
];
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status });
const settle = () => new Promise((resolve) => setTimeout(resolve));
const button = (label: string) => Array.from(document.body.querySelectorAll('button')).find((item) => item.textContent?.trim() === label) as HTMLButtonElement;

async function open(...responses: Response[]) {
  const fetcher = vi.fn();
  for (const response of responses) fetcher.mockResolvedValueOnce(response);
  vi.stubGlobal('fetch', fetcher);
  const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
  const fixture = TestBed.createComponent(SessionTakeover);
  const closed = vi.fn();
  fixture.componentInstance.closed.subscribe(closed);
  fixture.detectChanges();
  await settle();
  fixture.detectChanges();
  await fixture.whenStable();
  return { fixture, fetcher, navigate, closed };
}

/** Elige una sesión de la lista. */
async function pick(fixture: { detectChanges(): void; whenStable(): Promise<unknown> }, device: string) {
  Array.from(document.body.querySelectorAll('label')).find((item) => item.textContent!.includes(device))!.querySelector<HTMLInputElement>('input[type="radio"]')!.click();
  fixture.detectChanges();
  await fixture.whenStable();
}

describe('SessionTakeover', () => {
  beforeEach(() => TestBed.configureTestingModule({ providers: [{ provide: SessionSource, useClass: HttpSessionSource }] }));
  afterEach(() => vi.unstubAllGlobals());

  it('lista las sesiones abiertas y no cierra nada hasta que se le pide', async () => {
    const { fetcher, navigate } = await open(json({ sessions: SESSIONS }));
    const text = document.body.textContent ?? '';
    expect(text).toContain('Ya tienes 2 sesiones abiertas');
    expect(text).toContain('Elige cuál cerrar');
    // Sin elegir no se puede cerrar ninguna.
    expect(button('Cerrar y entrar aquí').disabled).toBe(true);
    expect(text).toContain('Chrome · Windows');
    expect(text).toContain('Abierta hace 2 horas');
    expect(text).toContain('Abierta hace 3 días');
    expect(fetcher).toHaveBeenCalledTimes(1);
    expect(navigate).not.toHaveBeenCalled();
  });

  it('cierra la elegida y va al inicio', async () => {
    const { fixture, fetcher, navigate } = await open(json({ sessions: SESSIONS }), json({ ok: true }), json({ user: { id: 'u1', name: 'Ana', email: 'ana@ejemplo.com', avatarUrl: null }, roles: [], permissions: [] }));
    await pick(fixture, 'Safari · iPhone');
    button('Cerrar y entrar aquí').click();
    await settle();
    expect(fetcher).toHaveBeenCalledWith('/api/auth/takeover', expect.objectContaining({ method: 'POST', body: JSON.stringify({ close: 'b2' }) }));
    expect(navigate).toHaveBeenCalledWith('/home');
  });

  it('se queda y lo dice cuando falla tomar el control', async () => {
    const { fixture, navigate } = await open(json({ sessions: SESSIONS }), json({ error: { code: 'X' } }, 503));
    await pick(fixture, 'Chrome · Windows');
    button('Cerrar y entrar aquí').click();
    await settle();
    fixture.detectChanges();
    expect(document.body.textContent).toContain('No se pudo cerrar la otra sesión');
    expect(navigate).not.toHaveBeenCalled();
  });

  it('vuelve a preguntar con la lista nueva cuando el sitio se ocupó mientras tanto', async () => {
    const later = [SESSIONS[0], { id: 'c3', device: 'Edge · Windows', mobile: false, openedAt: new Date().toISOString() }];
    const { fixture, navigate } = await open(json({ sessions: SESSIONS }), json({ error: { code: 'SESSION_LIMIT' } }, 409), json({ sessions: later }));
    await pick(fixture, 'Safari · iPhone');
    button('Cerrar y entrar aquí').click();
    await settle();
    fixture.detectChanges();
    await fixture.whenStable();
    expect(document.body.textContent).toContain('Edge · Windows');
    expect(document.body.textContent).toContain('Las sesiones cambiaron. Elige otra vez.');
    expect(button('Cerrar y entrar aquí').disabled).toBe(true);
    expect(navigate).not.toHaveBeenCalled();
  });

  it('cancelar deja la otra sesión y cierra esta', async () => {
    const { fetcher, navigate, closed } = await open(json({ sessions: SESSIONS }), json({ ok: true }));
    button('Cancelar').click();
    await settle();
    expect(fetcher).toHaveBeenLastCalledWith('/api/auth/logout', expect.objectContaining({ method: 'POST' }));
    expect(navigate).toHaveBeenCalledWith('/login', { replaceUrl: true });
    expect(closed).toHaveBeenCalledWith('');
  });

  it('va al inicio cuando no hay nada pendiente, y avisa de una sesión terminada', async () => {
    const done = await open(json({ sessions: null }));
    expect(done.navigate).toHaveBeenCalledWith('/home');
    const over = await open(json({ error: { code: 'SESSION_EXPIRED' } }, 401));
    expect(over.closed).toHaveBeenCalledWith('La sesión venció. Vuelve a entrar.');
  });

  it('toma el control de inmediato cuando la otra sesión ya no está', async () => {
    const { fetcher, navigate } = await open(json({ sessions: [] }), json({ ok: true }), json({ user: { id: 'u1', name: 'Ana', email: 'ana@ejemplo.com', avatarUrl: null }, roles: [], permissions: [] }));
    await settle();
    expect(fetcher).toHaveBeenCalledWith('/api/auth/takeover', expect.objectContaining({ method: 'POST' }));
    expect(navigate).toHaveBeenCalledWith('/home');
  });

  it('cuenta en palabras el tiempo desde que se abrió', () => {
    const now = Date.parse('2026-12-23T12:00:00Z');
    expect(openedAgo('2026-12-23T11:59:40Z', now)).toBe('hace un momento');
    expect(openedAgo('2026-12-23T11:55:00Z', now)).toBe('hace 5 minutos');
    expect(openedAgo('2026-12-22T11:00:00Z', now)).toBe('ayer');
    expect(openedAgo('', now)).toBe('hace un momento');
  });

  it('sigue preguntando cuando cancelar no pudo cerrar esta sesión', async () => {
    const { fixture, navigate, closed } = await open(json({ sessions: SESSIONS }), json({ error: { code: 'LOGOUT_FAILED' } }, 502));
    button('Cancelar').click();
    await settle();
    fixture.detectChanges();
    expect(document.body.textContent).toContain('No se pudo cancelar');
    expect(button('Cerrar y entrar aquí')).toBeDefined();
    expect(navigate).not.toHaveBeenCalled();
    expect(closed).not.toHaveBeenCalled();
  });

  it('vuelve al inicio de sesión, no a una pregunta vacía, cuando no puede tomar una sesión ya cerrada', async () => {
    const { closed, navigate } = await open(json({ sessions: [] }), json({ error: { code: 'X' } }, 503));
    await settle();
    expect(closed).toHaveBeenCalledWith('No se pudo entrar. Vuelve a entrar.');
    expect(document.body.querySelector('[role="dialog"]')).toBeNull();
    expect(navigate).not.toHaveBeenCalled();
  });
});
