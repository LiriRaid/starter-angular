import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import { itemFramingKey, type ImageFocus, type StoreSection } from '@core/store-design/store-design';
import { settingItems, settingNumber, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';

/** Una galería de fotos cuadradas en las columnas elegidas; dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-gallery-section',
  imports: [StoreImageFraming],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" [style.--columns]="columns()" style="--columns-mobile: 2">
      @for (image of items(); track $index) {
        <img class="store-photo" storeImageFraming [section]="section()" [image]="image['imageUrl'] || ''" [frameKey]="frameKey('images', image, 'imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="image['imageUrl']" [alt]="image['alt']" />
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreGallerySection {
  readonly section = input.required<StoreSection>();
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  protected readonly frameKey = itemFramingKey;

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
