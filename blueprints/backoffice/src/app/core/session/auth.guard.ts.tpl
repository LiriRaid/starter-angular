import { inject } from '@angular/core';
import { Router, type CanActivateFn } from '@angular/router';

import { SessionService } from './session.service';

/**
 * Las pantallas del panel piden sesión. La primera entrada espera la respuesta; con la sesión ya confirmada, la pantalla
 * abre al instante y la sesión se revisa detrás; si ya no vale, se va al login.
 */
export const authGuard: CanActivateFn = async () => {
  const session = inject(SessionService);
  const router = inject(Router);
  const review = session.checkFor(router.currentNavigation());
  if (session.signedIn() && !session.signingOut()) {
    void review.then(() => (session.signedIn() ? undefined : router.navigateByUrl(session.loginUrl())));
    return true;
  }
  return (await review) || router.parseUrl(session.loginUrl());
};
