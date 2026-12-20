import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import type { ImageFocus, StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { sectionProducts, settingItems, settingNumber, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';

/** Una cuadrícula de productos con un enlace a ver todos; cuatro por fila, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-catalog-section',
  imports: [SaButton, StoreImageFraming],
  template: `
    <div class="store-row">
      <h2 class="store-title">{{ text('heading') }}</h2>
      @if (text('buttonLabel')) {
        <sa-button styleClass="store-link" variant="text" [href]="text('buttonHref') || null" [disabled]="!text('buttonHref')" [label]="text('buttonLabel')" trailingIcon="ArrowRight" trailingIconSize="14" />
      }
    </div>
    <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
      @for (product of products(); track $index; let index = $index) {
        <div class="store-product">
          <img storeImageFraming [section]="section()" [image]="productImage(index)" [frameKey]="'product:' + index" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="product.image" alt="" />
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
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  protected productImage(index: number): string { return settingItems(this.section(), 'products')[index]?.['imageUrl'] ?? ''; }

  protected readonly products = computed(() => sectionProducts(this.section(), settingNumber(this.section(), 'limit', 0)));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
