import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { sectionProducts, settingNumber, settingText } from './section-content';

/** Una cuadrícula de productos con un enlace a ver todos; cuatro por fila, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-catalog-section',
  imports: [SaButton],
  template: `
    <div class="store-row">
      <h2 class="store-title">{{ text('heading') }}</h2>
      @if (text('buttonLabel')) {
        <sa-button styleClass="store-link" variant="text" [href]="text('buttonHref') || null" [disabled]="!text('buttonHref')" [label]="text('buttonLabel')" trailingIcon="ArrowRight" trailingIconSize="14" />
      }
    </div>
    <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
      @for (product of products(); track $index) {
        <div class="store-product">
          <img [src]="product.image" alt="" />
          <span class="store-product-name">{{ product.name }}</span>
          <span class="store-product-price">{{ product.price }}</span>
        </div>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCatalogSection {
  readonly section = input.required<StoreSection>();

  protected readonly products = computed(() => sectionProducts(this.section(), settingNumber(this.section(), 'limit', 0)));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
