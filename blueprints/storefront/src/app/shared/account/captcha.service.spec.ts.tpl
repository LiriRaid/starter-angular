import { TestBed } from '@angular/core/testing';

import { CAPTCHA_SITE_KEY, CaptchaService } from './captcha.service';

describe('CaptchaService', () => {
  type Options = { sitekey: string; appearance: string; callback: (token: string) => void; 'error-callback': () => void };
  let options: Options;
  const turnstile = { render: vi.fn((_target: HTMLElement, value: Options) => ((options = value), 'widget-1')), remove: vi.fn() };

  const create = (key: string) => {
    TestBed.configureTestingModule({ providers: [{ provide: CAPTCHA_SITE_KEY, useValue: key }] });
    return TestBed.inject(CaptchaService);
  };

  beforeEach(() => {
    vi.clearAllMocks();
    delete (window as { turnstile?: unknown }).turnstile;
    document.querySelectorAll('script[src*="turnstile"], .store-captcha').forEach((node) => node.remove());
  });

  it('no pide nada mientras no haya una clave de sitio configurada', async () => {
    await expect(create('').token()).resolves.toBeUndefined();
    expect(document.querySelector('script[src*="turnstile"]')).toBeNull();
  });

  it('carga el widget una vez, entrega su token y lo retira', async () => {
    (window as { turnstile?: unknown }).turnstile = turnstile;
    const token = create('clave-publica').token();
    await vi.waitFor(() => expect(turnstile.render).toHaveBeenCalled());
    expect(options.sitekey).toBe('clave-publica');
    expect(options.appearance).toBe('interaction-only');
    options.callback('token-1');
    await expect(token).resolves.toBe('token-1');
    expect(turnstile.remove).toHaveBeenCalledWith('widget-1');
    expect(document.querySelector('.store-captcha')).toBeNull();
  });

  it.each(['timeout-callback', 'unsupported-callback', 'expired-callback'] as const)('se rinde con %s en lugar de esperar para siempre', async (callback) => {
    (window as { turnstile?: unknown }).turnstile = turnstile;
    const token = create('clave-publica').token();
    await vi.waitFor(() => expect(turnstile.render).toHaveBeenCalled());
    (options as unknown as Record<string, () => void>)[callback]!();
    await expect(token).rejects.toThrow('No pudimos comprobar');
    expect(document.querySelector('.store-captcha')).toBeNull();
  });

  it('se rinde tras dos minutos sin respuesta', async () => {
    (window as { turnstile?: unknown }).turnstile = turnstile;
    const service = create('clave-publica');
    vi.useFakeTimers();
    try {
      const failed = expect(service.token()).rejects.toThrow('No pudimos comprobar');
      await vi.advanceTimersByTimeAsync(120_000);
      await failed;
      expect(turnstile.remove).toHaveBeenCalled();
    } finally {
      vi.useRealTimers();
    }
  });

  it('lo dice cuando no puede saber que quien pide es una persona', async () => {
    (window as { turnstile?: unknown }).turnstile = turnstile;
    const token = create('clave-publica').token();
    await vi.waitFor(() => expect(turnstile.render).toHaveBeenCalled());
    options['error-callback']();
    await expect(token).rejects.toThrow('No pudimos comprobar');
  });
});
