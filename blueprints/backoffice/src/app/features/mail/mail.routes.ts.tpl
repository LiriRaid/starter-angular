import { Routes } from '@angular/router';

import { optionalSlug } from '@shared/utils/optional-slug-route';

export const MAIL_ROUTES: Routes = [
  {
    matcher: optionalSlug,
    loadComponent: () => import('./mail').then((m) => m.Mail),
  },
];
