import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import { itemFramingKey, type ImageFocus, type StoreSection } from '@core/store-design/store-design';
import { settingItems, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';

/** Cuatro imágenes con su pie, en una fila; dos por fila en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-four-images-section',
  imports: [StoreImageFraming],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
      @for (item of items('items'); track $index) {
        <figure class="store-tile">
          <img storeImageFraming [section]="section()" [image]="item['imageUrl'] || ''" [frameKey]="frameKey('items', item, 'imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="item['imageUrl']" alt="" />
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
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  protected readonly frameKey = itemFramingKey;

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected items(key: string) {
    return settingItems(this.section(), key);
  }
}
