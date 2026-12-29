import { TestBed } from '@angular/core/testing';

import { SESSION_LOST } from '@core/http/api-request';
import { HttpSessionSource } from './http-session.source';
import { SessionService } from './session.service';
import { SessionSource } from './session.source';

describe('HttpSessionSource', () => {
  const answer = (status: number, body: unknown = {}) => {
    const request = vi.fn(async () => new Response(JSON.stringify(body), { status }));
    vi.stubGlobal('fetch', request);
    return request;
  };

  afterEach(() => vi.unstubAllGlobals());

  it('toma un 401 como que nadie ha entrado, sin anunciar una sesión perdida', async () => {
    answer(401);
    const lost = vi.fn();
    window.addEventListener(SESSION_LOST, lost);
    await expect(new HttpSessionSource().current(false)).resolves.toEqual({ state: null, problem: null });
    window.removeEventListener(SESSION_LOST, lost);
    expect(lost).not.toHaveBeenCalled();
  });

  it('pregunta al servidor una sola vez cuando se pierde la sesión, no otra por cada 401', async () => {
    const request = answer(401);
    TestBed.configureTestingModule({ providers: [{ provide: SessionSource, useClass: HttpSessionSource }] });
    TestBed.inject(SessionService);
    window.dispatchEvent(new Event(SESSION_LOST));
    await new Promise((resolve) => setTimeout(resolve, 20));
    expect(request).toHaveBeenCalledTimes(1);
  });

  it('deja de escuchar cuando termina la aplicación', async () => {
    const request = answer(401);
    TestBed.configureTestingModule({ providers: [{ provide: SessionSource, useClass: HttpSessionSource }] });
    TestBed.inject(SessionService);
    TestBed.resetTestingModule();
    window.dispatchEvent(new Event(SESSION_LOST));
    expect(request).not.toHaveBeenCalled();
  });

  it('dice por qué no hay sesión cuando el servidor lo cuenta, y conserva el acceso ante un fallo del servidor', async () => {
    answer(409, { error: { code: 'SESSION_REPLACED' } });
    await expect(new HttpSessionSource().current(false)).resolves.toEqual({ state: null, problem: 'replaced' });
    answer(503);
    await expect(new HttpSessionSource().current(false)).rejects.toThrow();
  });
});
