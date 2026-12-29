import { Routes } from '@angular/router';
import { DOC_PAGES } from './docs.data';

/** Una ruta por página de la documentación; `/docs` abre la primera. */
export const DOCS_ROUTES: Routes = [
  { path: '', redirectTo: DOC_PAGES[0].id, pathMatch: 'full' },
  ...DOC_PAGES.map((page) => ({
    path: page.id,
    data: { page: page.id },
    loadComponent: () => import('./docs').then((m) => m.Docs),
  })),
];
