import { TestBed } from '@angular/core/testing';

import { AccountService } from './account.service';
import { CAPTCHA_SITE_KEY } from './captcha.service';
import { HttpAccountService } from './http-account.service';

describe('HttpAccountService', () => {
  const reply = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
  let fetch: ReturnType<typeof vi.fn>;

  beforeEach(() => {
    fetch = vi.fn(async () => reply(null));
    vi.stubGlobal('fetch', fetch);
    TestBed.configureTestingModule({ providers: [{ provide: AccountService, useClass: HttpAccountService }, { provide: CAPTCHA_SITE_KEY, useValue: '' }] });
  });
  afterEach(() => vi.unstubAllGlobals());

  it('lee la sesión de la API', async () => {
    fetch.mockResolvedValueOnce(reply({ id: 'u1', email: 'ana@example.test', name: 'Ana' }));
    const account = TestBed.inject(AccountService);
    await account.start();
    expect(fetch.mock.calls[0]![0]).toBe('/api/account/session');
    expect(account.customer()?.name).toBe('Ana');
  });

  it('comprueba el código que escribe el cliente y toma el cliente que responde', async () => {
    fetch.mockResolvedValueOnce(reply({ id: 'u1', email: 'ana@example.test' }));
    const account = TestBed.inject(AccountService);
    await account.verifyCode(' Ana@Example.test ', '12 34');
    const [url, init] = fetch.mock.calls[0]!;
    expect(url).toBe('/api/account/verify');
    expect(JSON.parse((init as RequestInit).body as string)).toEqual({ email: 'ana@example.test', code: '1234' });
    expect(account.customer()?.id).toBe('u1');
  });

  it('explica con palabras que entiende el cliente por qué falló', async () => {
    fetch.mockResolvedValueOnce(reply({ error: { code: 'CODE_INVALID' } }, 400));
    await expect(TestBed.inject(AccountService).verifyCode('ana@example.test', '1')).rejects.toThrow('El código no es correcto');
  });
});
