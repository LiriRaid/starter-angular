import { Routes } from '@angular/router';

/** Usuarios, roles y permisos comparten feature (y su servicio), con una dirección cada uno. */
export const USERS_ROUTES: Routes = [{ path: '', loadComponent: () => import('./users').then((m) => m.Users) }];
export const ROLES_ROUTES: Routes = [{ path: '', loadComponent: () => import('./roles').then((m) => m.Roles) }];
export const PERMISSIONS_ROUTES: Routes = [{ path: '', loadComponent: () => import('./permissions').then((m) => m.Permissions) }];
