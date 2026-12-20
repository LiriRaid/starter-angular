import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import { itemFramingKey, type ImageFocus, type StoreSection } from '@core/store-design/store-design';
import { settingItems } from './section-content';
import { StoreImageFraming } from './store-image-framing';

/** Dos imágenes grandes con su título encima; una debajo de otra en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-two-images-section',
  imports: [StoreImageFraming],
  template: `
    <div class="store-grid" style="--columns: 2; --columns-mobile: 1">
      @for (item of items(); track $index) {
        <figure class="store-banner">
          <img storeImageFraming [section]="section()" [image]="item['imageUrl'] || ''" [frameKey]="frameKey('items', item, 'imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="item['imageUrl']" alt="" />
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
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  protected readonly frameKey = itemFramingKey;

  protected items() {
    return settingItems(this.section(), 'items');
  }
}
