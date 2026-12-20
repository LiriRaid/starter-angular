import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import { sampleImage, type ImageFocus, type StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';

/** Un producto destacado junto a su foto; uno debajo de otro en un ancho de móvil. Es de muestra hasta que haya catálogo. */
@Component({
  selector: '__PREFIX__-store-featured-product-section',
  imports: [SaButton, StoreImageFraming],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-split">
      <img storeImageFraming [section]="section()" [image]="text('imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="text('imageUrl') || image" alt="" />
      <div class="store-text">
        <p class="store-eyebrow">Producto de muestra</p>
        <h3 class="store-heading">Bolso de cuero</h3>
        <p class="store-product-price">$89.00</p>
        <p class="store-body">Cuero curtido al vegetal, cosido a mano.</p>
        <sa-button class="self-start" styleClass="store-button" label="Agregar al carrito" (onClick)="addToCart.emit(section())" />
      </div>
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFeaturedProductSection {
  readonly section = input.required<StoreSection>();
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  readonly addToCart = output<StoreSection>();

  protected readonly image = sampleImage(20, '');

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
