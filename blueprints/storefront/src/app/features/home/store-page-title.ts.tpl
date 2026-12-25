import { inject } from '@angular/core';
import type { ResolveFn } from '@angular/router';

import { StorefrontService } from '@shared/storefront/storefront.service';

/** El título de la pestaña es el nombre con que se publicó la página (Inicio, Tienda…), no el de su ruta. */
export const storePageTitle: ResolveFn<string> = (route) => {
  const slug = route.paramMap.get('page') ?? 'home';
  return inject(StorefrontService).design().pages.find((page) => page.slug === slug)?.name ?? 'Página no encontrada';
};
