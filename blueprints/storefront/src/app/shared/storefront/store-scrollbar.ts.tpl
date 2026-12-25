import { DOCUMENT, DestroyRef, effect, inject } from '@angular/core';

import { storeVariables } from '@shared/store-design/store-theme';
import { StorefrontService } from './storefront.service';

/** Pinta la barra de desplazamiento de la tienda con sus colores mientras viva la página que lo llama. */
export function useStoreScrollbar(): void {
  const store = inject(StorefrontService);
  const root = inject(DOCUMENT).documentElement;
  const previousThumb = root.style.getPropertyValue('--store-scrollbar-thumb');
  const previousPriority = root.style.getPropertyPriority('--store-scrollbar-thumb');
  const hadClass = root.classList.contains('store-scrollbar-root');
  root.classList.add('store-scrollbar-root');
  effect(() => {
    root.style.setProperty('--store-scrollbar-thumb', storeVariables(store.look())['--store-scrollbar-thumb'] ?? '');
  });
  inject(DestroyRef).onDestroy(() => {
    if (previousThumb) root.style.setProperty('--store-scrollbar-thumb', previousThumb, previousPriority);
    else root.style.removeProperty('--store-scrollbar-thumb');
    if (!hadClass) root.classList.remove('store-scrollbar-root');
  });
}
