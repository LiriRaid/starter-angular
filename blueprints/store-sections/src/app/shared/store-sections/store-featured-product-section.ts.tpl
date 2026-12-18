import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { sampleImage, type StoreSection } from '@core/store-design/store-design';
import { settingText } from './section-content';

/** Un producto destacado junto a su foto; uno debajo de otro en un ancho de móvil. Es de muestra hasta que haya catálogo. */
@Component({
  selector: '__PREFIX__-store-featured-product-section',
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-split">
      <img [src]="image" alt="" />
      <div class="store-text">
        <p class="store-eyebrow">Producto de muestra</p>
        <h3 class="store-heading">Bolso de cuero</h3>
        <p class="store-product-price">$89.00</p>
        <p class="store-body">Cuero curtido al vegetal, cosido a mano.</p>
        <span class="store-button self-start">Agregar al carrito</span>
      </div>
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFeaturedProductSection {
  readonly section = input.required<StoreSection>();

  protected readonly image = sampleImage(20, '');

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
