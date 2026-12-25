import { ChangeDetectionStrategy, Component } from '@angular/core';

import { settingItems, settingNumber, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StoreLazy, StoreSet } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Una galería de fotos cuadradas en las columnas elegidas; dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-gallery-section',
  imports: [StoreImageFraming, StoreLazy, StoreSet],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" [style.--columns]="columns()" style="--columns-mobile: 2">
      @for (image of items(); track $index) {
        <img appStoreLazy
          class="store-photo"
          saImageFraming
          [section]="section()"
          [image]="image['imageUrl'] || ''"
          [frameKey]="frameKey('images', image, 'imageUrl')"
          [preview]="preview()"
          [device]="device()"
          (framingChange)="framingChange.emit($event)"
          [appStoreSet]="image['imageUrl']!"
          [src]="sized(image['imageUrl']!, 640)"
          [alt]="image['alt']"
        />
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreGallerySection extends StoreFramedSection {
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
