import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { settingItems } from './section-content';

/** Dos imágenes grandes con su título encima; una debajo de otra en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-two-images-section',
  template: `
    <div class="store-grid" style="--columns: 2; --columns-mobile: 1">
      @for (item of items(); track $index) {
        <figure class="store-banner">
          <img [src]="item['imageUrl']" alt="" />
          @if (item['heading']) {
            <figcaption>{{ item['heading'] }}</figcaption>
          }
        </figure>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreTwoImagesSection {
  readonly section = input.required<StoreSection>();

  protected items() {
    return settingItems(this.section(), 'items');
  }
}
