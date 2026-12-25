import { Injector, computed, inject, makeEnvironmentProviders, provideAppInitializer, provideEnvironmentInitializer, type EnvironmentProviders } from '@angular/core';
import { Router } from '@angular/router';

import { CartService, cartLineId } from '@shared/cart/cart.service';
import { CatalogService } from '@shared/catalog/catalog.service';
import { NewsletterService } from '@shared/newsletter/newsletter.service';
import { STORE_CART_COUNT } from '@shared/store-sections/store-cart';
import { STORE_PAGES } from '@shared/store-sections/store-empty';
import { StoreShopMemory } from '@shared/store-sections/store-shop-memory';
import { forgetShopElsewhere } from './shop-visit';
import { STORE_HEADER_OPEN, type StoreHeaderTarget } from '@shared/store-sections/store-header-open';
import { STORE_NEWSLETTER } from '@shared/store-sections/store-newsletter';
import { STORE_CART_ADD, STORE_LIKES, STORE_PRODUCTS, STORE_PRODUCT_LINK, STORE_PRODUCT_SEARCH, type ProductQuery } from '@shared/store-sections/store-products';

import { AlertService } from '@shared/services/alert.service';

import { productSearchResults, provideStoreSearch } from '@shared/store-sections/store-search';

import { StorefrontService } from './storefront.service';

/** El boletín se guarda en `NewsletterService`: desde fuera solo se puede agregar un correo, no leerlos. */
const NOT_A_PERSON = 'No pudimos comprobar que eres una persona. Inténtalo de nuevo.';

export const provideNewsletter = () => ({
  provide: STORE_NEWSLETTER,
  useFactory: () => {
    const newsletter = inject(NewsletterService);
    const alerts = inject(AlertService);
    const injector = inject(Injector);
    const refuse = (reason: string): never => {
      alerts.showError('No te suscribimos', reason);
      throw new Error(reason);
    };
    return async (email: string): Promise<void> => {
      // La comprobación de persona se descarga al suscribirse: no pesa en el arranque.
      let captcha: string | undefined;
      try {
        const { CaptchaService } = await import('@shared/account/captcha.service');
        captcha = await injector.get(CaptchaService).token();
      } catch {
        refuse(NOT_A_PERSON);
      }
      try {
        await newsletter.subscribe(email, captcha);
      } catch (error) {
        refuse(error instanceof Error ? error.message : 'Inténtalo de nuevo.');
      }
      alerts.showSuccess('Suscripción lista', 'Te escribiremos con las novedades de la tienda.');
    };
  },
});

/** Las secciones de productos dibujan el catálogo publicado; el carrito guarda producto y variante juntos. */
const provideCatalog = () => [
  // Si tu servidor de imágenes las entrega al tamaño en que se ven, dalo aquí: { provide: STORE_IMAGE, useFactory: () => cloudflareImages(…) }.
  { provide: STORE_PRODUCTS, useFactory: () => inject(CatalogService).products },
  {
    provide: STORE_PRODUCT_LINK,
    useFactory: () => {
      const router = inject(Router);
      return { href: (key: string) => `/product/${key}`, open: (key: string) => void router.navigateByUrl(`/product/${key}`) };
    },
  },
  {
    provide: STORE_PRODUCT_SEARCH,
    useFactory: () => {
      const catalog = inject(CatalogService);
      return { cached: (query: ProductQuery) => catalog.cached(query), fetch: (query: ProductQuery) => catalog.search(query) };
    },
  },
  {
    provide: STORE_LIKES,
    useFactory: () => {
      const catalog = inject(CatalogService);
      return { liked: catalog.liked, shift: catalog.likeShift, totals: catalog.likeTotals, toggle: (id: string) => void catalog.toggleLike(id) };
    },
  },
  {
    provide: STORE_CART_ADD,
    useFactory: () => {
      const cart = inject(CartService);
      return (productId: string, size: string, quantity: number) => cart.add(cartLineId(productId, size), quantity);
    },
  },
];

/** La tienda espera el documento del diseño antes de la primera página, en el servidor y en el navegador; el header cuenta su carrito real y el boletín guarda. */
export const provideStorefront = (): EnvironmentProviders =>
  makeEnvironmentProviders([
    provideAppInitializer(() => inject(StorefrontService).load()),
    provideAppInitializer(() => inject(CatalogService).load()),
    provideEnvironmentInitializer(() => forgetShopElsewhere(inject(Router), inject(StoreShopMemory))),
    { provide: STORE_CART_COUNT, useFactory: () => inject(CartService).count },
    provideNewsletter(),
    // El buscador del header encuentra los productos publicados.
    provideStoreSearch(() => {
      const catalog = inject(CatalogService);
      return async (term) => productSearchResults((await catalog.search({ text: term, category: '', type: '', brand: '', size: '', page: 0, pageSize: 8 })).items);
    }),
    {
      provide: STORE_HEADER_OPEN,
      useFactory: () => {
        const router = inject(Router);
        const cart = inject(CartService);
        return (target: StoreHeaderTarget) => {
          if (target === 'account') void router.navigateByUrl('/profile');
          else cart.open.set(true);
        };
      },
    },
    {
      provide: STORE_PAGES,
      useFactory: () => {
        const store = inject(StorefrontService);
        return computed(() => store.design().pages);
      },
    },
    ...provideCatalog(),
  ]);
