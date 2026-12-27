import { Injectable, inject } from '@angular/core';

import { API_ORIGIN, apiRequest } from '@core/http/api-request';
import { AccountService, type Customer } from './account.service';
import { CaptchaService } from './captcha.service';

const MESSAGES: Readonly<Record<string, string>> = {
  RATE_LIMITED: 'Demasiados intentos. Espera un minuto y vuelve a intentarlo.',
  CODE_INVALID: 'El código no es correcto o ya venció.',
  EMAIL_INVALID: 'Revisa el correo: no parece válido.',
  CAPTCHA_FAILED: 'No pudimos comprobar que eres una persona. Inténtalo de nuevo.',
};

/**
 * La cuenta del cliente contra tu API, con la sesión en una cookie que pone tu backend. Endpoints que espera (cámbialos
 * por los tuyos): `GET /api/account/session` → `Customer | null`; `POST /api/account/code` con `{ email, captcha? }`;
 * `POST /api/account/verify` con `{ email, code }` → `Customer`; `PATCH /api/account` con `{ name }` → `Customer`;
 * `GET /api/account/google?redirect=` empieza la entrada con Google y vuelve a `redirect` (tu servidor solo acepta una
 * dirección de tu propia tienda: cualquier otra se rechaza, o serviría para llevar a tu cliente a otro sitio); `POST /api/account/sign-out`;
 * `GET /api/account/photo` → `{ url }`, `PUT` con el archivo en `photo` y `DELETE`.
 */
@Injectable()
export class HttpAccountService extends AccountService {
  private readonly captcha = inject(CaptchaService);

  protected override readSession(): Promise<Customer | null> {
    return apiRequest<Customer | null>('/api/account/session');
  }

  override async requestCode(email: string): Promise<void> {
    const captcha = await this.captcha.token();
    await apiRequest('/api/account/code', { method: 'POST', body: { email: email.trim().toLowerCase(), captcha }, messages: MESSAGES });
  }

  override async verifyCode(email: string, code: string): Promise<void> {
    const body = { email: email.trim().toLowerCase(), code: code.replace(/\s/g, '') };
    this.state.set(await apiRequest<Customer>('/api/account/verify', { method: 'POST', body, messages: MESSAGES }));
  }

  override async saveName(name: string): Promise<void> {
    this.state.set(await apiRequest<Customer>('/api/account', { method: 'PATCH', body: { name: name.slice(0, 80) }, messages: MESSAGES }));
  }

  override async signInWithGoogle(): Promise<void> {
    this.markGoogle(true);
    const redirect = `${this.document.location.origin}/sign-in`;
    this.document.location.assign(`${API_ORIGIN}/api/account/google?redirect=${encodeURIComponent(redirect)}`);
  }

  protected override async closeSession(): Promise<void> {
    await apiRequest('/api/account/sign-out', { method: 'POST' });
  }

  override async photoUrl(): Promise<string | null> {
    return (await apiRequest<{ url: string | null }>('/api/account/photo').catch(() => ({ url: null }))).url;
  }

  protected override async savePhoto(photo: Blob): Promise<void> {
    const form = new FormData();
    form.append('photo', photo);
    await apiRequest('/api/account/photo', { method: 'PUT', body: form, timeout: 60000 }).catch(() => {
      throw new Error('No se pudo subir tu foto. Inténtalo de nuevo.');
    });
  }

  override async removePhoto(): Promise<void> {
    await apiRequest('/api/account/photo', { method: 'DELETE' }).catch(() => {
      throw new Error('No se pudo eliminar tu foto. Inténtalo de nuevo.');
    });
  }
}
