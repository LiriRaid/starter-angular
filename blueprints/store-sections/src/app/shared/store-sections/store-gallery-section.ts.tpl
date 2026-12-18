import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { settingItems, settingNumber, settingText } from './section-content';

/** Una galería de fotos cuadradas en las columnas elegidas; dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-gallery-section',
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" [style.--columns]="columns()" style="--columns-mobile: 2">
      @for (image of items(); track $index) {
        <img class="store-photo" [src]="image['imageUrl']" [alt]="image['alt']" />
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreGallerySection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected items() {
    return settingItems(this.section(), 'images');
  }

  protected columns(): number {
    return settingNumber(this.section(), 'columns', 3);
  }
}
