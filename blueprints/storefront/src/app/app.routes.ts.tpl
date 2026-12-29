import { inject } from '@angular/core';
import { Router, Routes } from '@angular/router';

/**
 * La tienda: cada página del diseño en `/<su-dirección>` (Inicio en `/home`), la ficha de cada producto y de cada marca,
 * y la cuenta y el pedido del cliente. Las direcciones de la cuenta están reservadas (`STORE_APP_SLUGS`): ninguna página
 * del diseño puede llamarse así.
 */
export const routes: Routes = [
  { path: '', pathMatch: 'full', redirectTo: () => inject(Router).parseUrl('/home') },
  { path: 'sign-in', title: 'Entrar', loadComponent: () => import('@features/account/sign-in').then((m) => m.SignIn) },
  { path: 'profile', title: 'Tu cuenta', loadComponent: () => import('@features/account/profile').then((m) => m.Profile) },
  { path: 'profile/:slug', title: 'Tu cuenta', loadComponent: () => import('@features/account/profile').then((m) => m.Profile) },
  { path: 'orders', title: 'Mis pedidos', loadComponent: () => import('@features/account/orders').then((m) => m.OrdersPage) },
  { path: 'shopping-cart', pathMatch: 'full', redirectTo: 'shopping-cart/checkout' },
  { path: 'shopping-cart/checkout', title: 'Confirmar pedido', loadComponent: () => import('@features/checkout/checkout').then((m) => m.Checkout) },
  { path: 'product/:id', loadComponent: () => import('@features/product/product').then((m) => m.Product) },
  { path: 'brand/:brand', loadComponent: () => import('@features/brand/brand').then((m) => m.Brand) },
  { path: ':page', loadChildren: () => import('@features/home/home.routes').then((m) => m.HOME_ROUTES) },
  { path: '**', redirectTo: () => inject(Router).parseUrl('/home') },
];
