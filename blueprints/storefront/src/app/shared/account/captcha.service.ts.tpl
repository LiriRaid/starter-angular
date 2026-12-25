import { DOCUMENT, Injectable, InjectionToken, inject } from '@angular/core';

/**
 * La clave pública de tu widget de Cloudflare Turnstile, si quieres pedir la prueba de persona al entrar, al suscribirse y
 * al escribir sin cuenta. Vacía, no se pide ninguna (y tu backend no debe exigirla).
 */
const TURNSTILE_SITE_KEY = '';

export const CAPTCHA_SITE_KEY = new InjectionToken<string>('CAPTCHA_SITE_KEY', { providedIn: 'root', factory: () => TURNSTILE_SITE_KEY });

interface Turnstile {
  render(target: HTMLElement, options: Record<string, unknown>): string;
  remove(widget: string): void;
}

const SCRIPT = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';
const FAILED = 'No pudimos comprobar que eres una persona. Inténtalo de nuevo.';
/** Si Cloudflare no contesta de ninguna forma, el botón no se queda cargando para siempre. */
const PATIENCE_MS = 120_000;

/**
 * La prueba de que quien pide un código es una persona (Cloudflare Turnstile, que tu backend comprueba). Casi nunca se
 * ve: el widget solo aparece si Cloudflare necesita que el visitante toque algo.
 */
@Injectable({ providedIn: 'root' })
export class CaptchaService {
  private readonly key = inject(CAPTCHA_SITE_KEY);
  private readonly document = inject(DOCUMENT);
  private loading: Promise<Turnstile> | null = null;

  /** Un token de un solo uso, o nada si no hay clave. */
  async token(): Promise<string | undefined> {
    if (!this.key) return undefined;
    const turnstile = await this.load();
    const box = this.document.createElement('div');
    box.className = 'store-captcha';
    box.style.cssText = 'position:fixed;left:50%;bottom:1rem;transform:translateX(-50%);z-index:1100';
    this.document.body.append(box);
    let widget = '';
    let patience: ReturnType<typeof setTimeout> | undefined;
    try {
      return await new Promise<string>((resolve, reject) => {
        const giveUp = () => reject(new Error(FAILED));
        patience = setTimeout(giveUp, PATIENCE_MS);
        widget = turnstile.render(box, {
          sitekey: this.key,
          appearance: 'interaction-only',
          callback: resolve,
          'error-callback': giveUp,
          'timeout-callback': giveUp,
          'expired-callback': giveUp,
          'unsupported-callback': giveUp,
        });
      });
    } finally {
      clearTimeout(patience);
      if (widget) turnstile.remove(widget);
      box.remove();
    }
  }

  private load(): Promise<Turnstile> {
    const ready = () => (this.document.defaultView as unknown as { turnstile?: Turnstile }).turnstile;
    const loaded = ready();
    if (loaded) return Promise.resolve(loaded);
    return (this.loading ??= new Promise<Turnstile>((resolve, reject) => {
      const script = this.document.createElement('script');
      script.src = SCRIPT;
      script.async = true;
      script.onload = () => resolve(ready()!);
      script.onerror = () => {
        // Sin red o bloqueado: la próxima vez se intenta de nuevo.
        this.loading = null;
        script.remove();
        reject(new Error(FAILED));
      };
      this.document.head.append(script);
    }));
  }
}
