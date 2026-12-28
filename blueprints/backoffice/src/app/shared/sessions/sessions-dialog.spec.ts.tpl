import { TestBed } from '@angular/core/testing';

import { SessionSource } from '@core/session/session.source';
import { HttpSessionSource } from '@core/session/http-session.source';
import { AlertService } from '@shared/services';
import { SessionsDialog } from './sessions-dialog';
import { SessionsDialogService } from './sessions-dialog.service';

const SESSIONS = [
  { id: 'a1', device: 'Chrome · Windows', mobile: false, current: true, openedAt: new Date(Date.now() - 3600_000).toISOString() },
  { id: 'b2', device: 'Chrome · Android', mobile: true, current: false, openedAt: new Date().toISOString() },
];
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status });
const settle = () => new Promise((resolve) => setTimeout(resolve));
const button = (label: string) => Array.from(document.body.querySelectorAll('button')).find((item) => (item.getAttribute('aria-label') ?? item.textContent ?? '').trim() === label);

describe('SessionsDialog', () => {
  const alerts = { showSuccess: vi.fn(), showError: vi.fn() };
  const open = async (...responses: Response[]) => {
    const fetcher = vi.fn();
    for (const response of responses) fetcher.mockResolvedValueOnce(response);
    vi.stubGlobal('fetch', fetcher);
    TestBed.configureTestingModule({ providers: [{ provide: AlertService, useValue: alerts }, { provide: SessionSource, useClass: HttpSessionSource }] });
    const fixture = TestBed.createComponent(SessionsDialog);
    const show = async () => {
      fixture.detectChanges();
      await settle();
      fixture.detectChanges();
      await fixture.whenStable();
    };
    await show();
    expect(fetcher).not.toHaveBeenCalled();
    TestBed.inject(SessionsDialogService).open();
    await show();
    return { fixture, fetcher, show };
  };
  afterEach(() => vi.unstubAllGlobals());

  it('lista las sesiones abiertas al abrirse, y solo las demás se pueden cerrar', async () => {
    await open(json({ sessions: SESSIONS }));
    const text = document.body.textContent!;
    for (const shown of ['Mis sesiones', 'Chrome · Windows', 'Este equipo', 'Chrome · Android', 'Abierta hace 1 hora']) expect(text).toContain(shown);
    expect(button('Cerrar sesión en Chrome · Windows')).toBeUndefined();
    expect(button('Cerrar sesión en Chrome · Android')).toBeDefined();
  });

  it('cierra otro dispositivo y vuelve a leer la lista', async () => {
    const { fetcher, show } = await open(json({ sessions: SESSIONS }), json({ ok: true }), json({ sessions: SESSIONS.slice(0, 1) }));
    button('Cerrar sesión en Chrome · Android')!.click();
    await show();
    expect(fetcher.mock.calls[1]).toEqual(['/api/sessions', expect.objectContaining({ method: 'DELETE', body: JSON.stringify({ id: 'b2' }) })]);
    expect(document.body.textContent).not.toContain('Chrome · Android');
    expect(alerts.showSuccess).toHaveBeenCalled();
  });

  it('no vuelve solo después de salir del panel', async () => {
    const { fixture } = await open(json({ sessions: SESSIONS }));
    fixture.destroy();
    expect(TestBed.inject(SessionsDialogService).visible()).toBe(false);
  });

  it('dice que no pudo leerlas, y lo intenta de nuevo', async () => {
    const { fetcher, show } = await open(json({ error: { code: 'X' } }, 503), json({ sessions: SESSIONS }));
    expect(document.body.textContent).toContain('No se pudieron leer tus sesiones.');
    button('Reintentar')!.click();
    await show();
    expect(fetcher).toHaveBeenCalledTimes(2);
    expect(document.body.textContent).toContain('Este equipo');
  });
});
