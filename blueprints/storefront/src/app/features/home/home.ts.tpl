import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { StorefrontService } from '@core/storefront/storefront.service';
import { StoreSections } from '@shared/store-sections/store-sections';

/** La portada de la tienda: las secciones del diseño publicado, con sus colores y el modo en que se ve. */
@Component({
  selector: '__PREFIX__-home',
  imports: [StoreSections],
  templateUrl: './home.html',
  styleUrl: './home.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Home {
  protected readonly store = inject(StorefrontService);
}
