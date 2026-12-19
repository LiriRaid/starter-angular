import { Routes } from '@angular/router';

export const IMAGE_LIBRARY_ROUTES: Routes = [
  { path: '', loadComponent: () => import('./image-library').then((m) => m.ImageLibrary) },
];
