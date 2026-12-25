import { ChangeDetectionStrategy, Component } from '@angular/core';

import { settingItems, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StoreLazy, StoreSet } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Cuatro imágenes con su pie, en una fila; dos por fila en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-four-images-section',
  imports: [StoreImageFraming, StoreLazy, StoreSet],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
      @for (item of items('items'); track $index) {
        <figure class="store-tile">
          <img appStoreLazy
            saImageFraming
            [section]="section()"
            [image]="item['imageUrl'] || ''"
            [frameKey]="frameKey('items', item, 'imageUrl')"
            [preview]="preview()"
            [device]="device()"
            (framingChange)="framingChange.emit($event)"
            [appStoreSet]="item['imageUrl']!"
            [src]="sized(item['imageUrl']!, 640)"
            alt=""
          />
          @if (item['caption']) {
            <figcaption>{{ item['caption'] }}</figcaption>
          }
        </figure>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFourImagesSection extends StoreFramedSection {
  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected items(key: string) {
    return settingItems(this.section(), key);
  }
}
