import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { NewsletterService } from './newsletter.service';

const MESSAGES: Readonly<Record<string, string>> = {
  RATE_LIMITED: 'Desde esta conexión ya se suscribieron varios correos hoy. Prueba mañana.',
  CAPTCHA_FAILED: 'No pudimos comprobar que eres una persona. Inténtalo de nuevo.',
  ALREADY_SUBSCRIBED: 'Ese correo ya está suscrito.',
};

/** El boletín en tu API: `POST /api/newsletter` con `{ email, captcha? }`. Tu backend manda la bienvenida. */
@Injectable()
export class HttpNewsletterService extends NewsletterService {
  override async subscribe(email: string, captcha?: string): Promise<void> {
    await apiRequest('/api/newsletter', { method: 'POST', body: { email, captcha }, messages: MESSAGES });
  }
}
