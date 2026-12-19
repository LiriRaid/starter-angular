import { Routes } from '@angular/router';

export const STORE_APPEARANCE_ROUTES: Routes = [
  { path: '', loadComponent: () => import('./store-appearance').then((m) => m.StoreAppearance) },
];
