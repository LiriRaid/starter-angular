import { Routes } from '@angular/router';

import { authGuard } from '@core/session/auth.guard';

/** A dónde va la raíz y cualquier dirección que no existe. */
const START = 'home';

export const routes: Routes = [
  { path: 'login', title: 'Iniciar sesión', loadComponent: () => import('@features/login/login').then((m) => m.Login) },
  {
    path: '',
    canActivate: [authGuard],
    canActivateChild: [authGuard],
    loadComponent: () => import('@features/app-shell/layout/main/main').then((m) => m.Main),
    children: [
      { path: '', pathMatch: 'full', redirectTo: START },
      { path: 'home', loadChildren: () => import('@features/home/home.routes').then((m) => m.HOME_ROUTES) },
      { path: 'metrics', loadChildren: () => import('@features/metrics/metrics.routes').then((m) => m.METRICS_ROUTES) },
      { path: 'notifications', loadChildren: () => import('@features/notifications/notifications.routes').then((m) => m.NOTIFICATIONS_ROUTES) },
      { path: 'users', loadChildren: () => import('@features/users/users.routes').then((m) => m.USERS_ROUTES) },
      { path: 'roles', loadChildren: () => import('@features/users/users.routes').then((m) => m.ROLES_ROUTES) },
      { path: 'permissions', loadChildren: () => import('@features/users/users.routes').then((m) => m.PERMISSIONS_ROUTES) },
      { path: 'orders', loadChildren: () => import('@features/orders/orders.routes').then((m) => m.ORDERS_ROUTES) },
      { path: 'customers', loadChildren: () => import('@features/customers/customers.routes').then((m) => m.CUSTOMERS_ROUTES) },
      { path: 'conversations', loadChildren: () => import('@features/conversations/conversations.routes').then((m) => m.CONVERSATIONS_ROUTES) },
      { path: 'mail', loadChildren: () => import('@features/mail/mail.routes').then((m) => m.MAIL_ROUTES) },
      { path: 'products', loadChildren: () => import('@features/products/products.routes').then((m) => m.PRODUCTS_ROUTES) },
      { path: 'preference-design', loadChildren: () => import('@features/preference-design/preference-design.routes').then((m) => m.PREFERENCE_DESIGN_ROUTES) },
      { path: 'docs', loadChildren: () => import('@features/docs/docs.routes').then((m) => m.DOCS_ROUTES) },
    ],
  },
  // Una dirección que no existe (un enlace viejo, uno mal escrito) va al inicio en vez de dejar la pantalla en blanco.
  { path: '**', redirectTo: START },
];
