import { inject, provideAppInitializer, type EnvironmentProviders } from '@angular/core';

import { SessionService } from './session.service';

/** Pide la sesión al arrancar, a la vez que el resto: la primera pantalla la usa. El login pregunta lo suyo. */
export const provideSessionStart = (): EnvironmentProviders =>
  provideAppInitializer(() => {
    if (location.pathname !== '/login') inject(SessionService).start();
  });
