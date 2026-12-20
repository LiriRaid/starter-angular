import { Routes } from '@angular/router';

/** La tienda: la portada en `/`; una dirección que no existe vuelve a ella. */
export const routes: Routes = [
  {
    path: '',
    loadChildren: () => import('@features/home/home.routes').then((m) => m.HOME_ROUTES),
  },
  {
    path: '**',
    redirectTo: '',
  },
];
