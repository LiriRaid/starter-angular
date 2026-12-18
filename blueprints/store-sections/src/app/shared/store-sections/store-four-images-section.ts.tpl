import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { settingItems, settingText } from './section-content';

/** Cuatro imágenes con su pie, en una fila; dos por fila en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-four-images-section',
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
      @for (item of items('items'); track $index) {
        <figure class="store-tile">
          <img [src]="item['imageUrl']" alt="" />
          @if (item['caption']) {
            <figcaption>{{ item['caption'] }}</figcaption>
          }
        </figure>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFourImagesSection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected items(key: string) {
    return settingItems(this.section(), key);
  }
}
