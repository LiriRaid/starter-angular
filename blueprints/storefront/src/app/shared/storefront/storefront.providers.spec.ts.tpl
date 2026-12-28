import { TestBed } from '@angular/core/testing';

import { CAPTCHA_SITE_KEY } from '@shared/account/captcha.service';
import { NewsletterService } from '@shared/newsletter/newsletter.service';
import { AlertService } from '@shared/services/alert.service';
import { STORE_NEWSLETTER } from '@shared/store-sections/store-newsletter';

import { provideNewsletter } from './storefront.providers';

describe('provideNewsletter', () => {
  const setup = (failure?: Error) => {
    const subscribe = vi.fn(async () => {
      if (failure) throw failure;
    });
    TestBed.configureTestingModule({ providers: [provideNewsletter(), { provide: CAPTCHA_SITE_KEY, useValue: '' }, { provide: NewsletterService, useValue: { subscribe } }] });
    return { save: TestBed.inject(STORE_NEWSLETTER), subscribe, alerts: TestBed.inject(AlertService) };
  };

  it('guarda la dirección por el puerto del boletín y lo dice', async () => {
    const { save, subscribe, alerts } = setup();
    const success = vi.spyOn(alerts, 'showSuccess');
    await save('reader@example.com');
    expect(subscribe).toHaveBeenCalledWith('reader@example.com', undefined);
    expect(success).toHaveBeenCalledWith('Suscripción lista', expect.any(String));
  });

  it('rechaza con el motivo que da el puerto, para que la tienda lo pueda decir', async () => {
    const { save, alerts } = setup(new Error('Ese correo ya está suscrito.'));
    const error = vi.spyOn(alerts, 'showError');
    await expect(save('reader@example.com')).rejects.toThrow('Ese correo ya está suscrito.');
    expect(error).toHaveBeenCalledWith('No te suscribimos', 'Ese correo ya está suscrito.');
  });
});
