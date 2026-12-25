import { TestBed } from '@angular/core/testing';
import { Router, provideRouter, type UrlTree } from '@angular/router';

import { authGuard } from './auth.guard';
import { InMemorySessionSource } from './in-memory-session.source';
import { SessionService } from './session.service';
import { SessionSource } from './session.source';

describe('authGuard', () => {
  const run = () => TestBed.runInInjectionContext(() => authGuard({} as never, {} as never)) as Promise<boolean | UrlTree>;

  beforeEach(() => TestBed.configureTestingModule({ providers: [provideRouter([]), { provide: SessionSource, useClass: InMemorySessionSource }] }));

  it('lets in whoever has a session', async () => {
    vi.spyOn(TestBed.inject(SessionService), 'checkFor').mockResolvedValue(true);
    expect(await run()).toBe(true);
  });

  it('sends to the login whoever has none', async () => {
    vi.spyOn(TestBed.inject(SessionService), 'checkFor').mockResolvedValue(false);
    const result = await run();
    expect(TestBed.inject(Router).serializeUrl(result as UrlTree)).toBe('/login');
  });
});
