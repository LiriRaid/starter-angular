import { ChangeDetectionStrategy, Component, computed, inject, output } from '@angular/core';

import { sampleImage, type StoreSection } from '@shared/store-design/store-design';
import { SaButton } from '@shared/components';
import { formatStorePrice, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StoreProductCard } from './store-product-card';
import { STORE_PRODUCTS, productsFor } from './store-products';
import { StoreLazy } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Un producto destacado junto a su foto; uno debajo de otro en un ancho de móvil. Es de muestra hasta que haya catálogo. */
@Component({
  selector: '__PREFIX__-store-featured-product-section',
  imports: [SaButton, StoreImageFraming, StoreProductCard, StoreLazy],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    @if (real() !== null) {
      @if (real(); as product) {
        <__PREFIX__-store-product-card class="store-featured" [product]="product" />
      }
    } @else {
    <div class="store-split">
      <img appStoreLazy
        saImageFraming
        [section]="section()"
        [image]="text('imageUrl')"
        [preview]="preview()"
        [device]="device()"
        (framingChange)="framingChange.emit($event)"
        [src]="sized(text('imageUrl') || image, 1200)"
        alt=""
      />
      <div class="store-text">
        <p class="store-eyebrow">Producto de muestra</p>
        <h3 class="store-heading text-caption-2-regular">Bolso de cuero</h3>
        <p class="store-product-price">{{ price }}</p>
        <p class="store-body">Cuero curtido al vegetal, cosido a mano.</p>
        <sa-button
          class="self-start"
          styleClass="store-button"
          label="Agregar al carrito"
          (onClick)="addToCart.emit(section())"
        />
      </div>
    </div>
    }
  `,
  styles: `
    .store-featured {
      width: min(100%, 22rem);
      margin-inline: auto;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFeaturedProductSection extends StoreFramedSection {
  readonly addToCart = output<StoreSection>();

  private readonly catalog = inject(STORE_PRODUCTS);
  /** El destacado más nuevo o, sin destacados, el más nuevo; `null` sin catálogo conectado, `undefined` sin productos. */
  protected readonly real = computed(() => {
    const catalog = this.catalog();
    return catalog ? (productsFor(catalog, 'featured')[0] ?? productsFor(catalog, 'all')[0]) : null;
  });

  protected readonly image = sampleImage(20, '');
  protected readonly price = formatStorePrice(89);

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
