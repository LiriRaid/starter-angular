import { Routes } from '@angular/router';

import { optionalSlug } from '@shared/utils/optional-slug-route';

export const CONVERSATIONS_ROUTES: Routes = [
  {
    matcher: optionalSlug,
    loadComponent: () => import('./conversations').then((m) => m.Conversations),
  },
];
