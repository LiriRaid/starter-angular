import type { Routes } from '@angular/router';

import { storePageTitle } from './store-page-title';

/** Una página del diseño publicado; `app.routes.ts` la monta en `/:page`, y la pestaña lleva el nombre de la página. */
export const HOME_ROUTES: Routes = [{ path: '', title: storePageTitle, loadComponent: () => import('./home').then((m) => m.Home) }];
