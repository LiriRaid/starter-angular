import { inject, provideAppInitializer, type EnvironmentProviders } from '@angular/core';

import { StorefrontService } from './storefront.service';

/** La tienda espera el documento del diseño antes de la primera página, en el servidor y en el navegador. */
export const provideStorefront = (): EnvironmentProviders => provideAppInitializer(() => inject(StorefrontService).load());
