import { ChangeDetectionStrategy, Component } from '@angular/core';

import { settingItems } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StorePan } from './store-pan';
import { StoreLazy, StoreSet } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Dos imágenes grandes con su título encima; una debajo de otra en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-two-images-section',
  imports: [StoreImageFraming, StorePan, StoreLazy, StoreSet],
  template: `
    <div class="store-grid" style="--columns: 2; --columns-mobile: 1">
      @for (item of items(); track $index) {
        <figure class="store-banner" [appStorePan]="pan()" [preview]="preview()">
          <img appStoreLazy
            [class.is-wide]="!!item['mobileImageUrl']"
            saImageFraming
            [section]="section()"
            [image]="item['imageUrl'] || ''"
            [frameKey]="frameKey('items', item, 'imageUrl')"
            [preview]="preview()"
            [device]="device()"
            (framingChange)="framingChange.emit($event)"
            [appStoreSet]="item['imageUrl'] ?? ''"
            shown="full"
            [src]="sized(item['imageUrl'] ?? '', 1200)"
            alt=""
          />
          @if (item['mobileImageUrl']) {
            <img class="is-narrow" saImageFraming [section]="section()" [image]="item['imageUrl'] || ''" [frameKey]="frameKey('items', item, 'imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="sized(item['mobileImageUrl']!, 828)" alt="" loading="lazy" />
          }
          @if (item['heading']) {
            <figcaption>{{ item['heading'] }}</figcaption>
          }
        </figure>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreTwoImagesSection extends StoreFramedSection {
  protected pan(): string {
    return String(this.section().settings['pan'] ?? 'none');
  }

  protected items() {
    return settingItems(this.section(), 'items');
  }
}
