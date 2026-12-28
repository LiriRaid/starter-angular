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

  it('takes a 401 as nobody signed in, without announcing a lost session', async () => {
    answer(401);
    const lost = vi.fn();
    window.addEventListener(SESSION_LOST, lost);
    await expect(new HttpSessionSource().current(false)).resolves.toEqual({ state: null, problem: null });
    window.removeEventListener(SESSION_LOST, lost);
    expect(lost).not.toHaveBeenCalled();
  });

  it('asks the server once when a session is lost, not again for each 401', async () => {
    const request = answer(401);
    TestBed.configureTestingModule({ providers: [{ provide: SessionSource, useClass: HttpSessionSource }] });
    TestBed.inject(SessionService);
    window.dispatchEvent(new Event(SESSION_LOST));
    await new Promise((resolve) => setTimeout(resolve, 20));
    expect(request).toHaveBeenCalledTimes(1);
  });

  it('stops listening when the application ends', async () => {
    const request = answer(401);
    TestBed.configureTestingModule({ providers: [{ provide: SessionSource, useClass: HttpSessionSource }] });
    TestBed.inject(SessionService);
    TestBed.resetTestingModule();
    window.dispatchEvent(new Event(SESSION_LOST));
    expect(request).not.toHaveBeenCalled();
  });

  it('says why there is no session when the server tells, and keeps the access on a server failure', async () => {
    answer(409, { error: { code: 'SESSION_REPLACED' } });
    await expect(new HttpSessionSource().current(false)).resolves.toEqual({ state: null, problem: 'replaced' });
    answer(503);
    await expect(new HttpSessionSource().current(false)).rejects.toThrow();
  });
});
