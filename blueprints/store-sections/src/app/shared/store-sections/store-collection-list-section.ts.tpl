import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { sampleCollections, settingNumber, settingText } from './section-content';

/** Colecciones o categorías con su foto y su nombre encima; tres por fila, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-collection-list-section',
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid" style="--columns: 3; --columns-mobile: 2">
      @for (collection of collections(); track $index) {
        <figure class="store-banner">
          <img [src]="collection.image" alt="" />
          <figcaption>{{ collection.name }}</figcaption>
        </figure>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCollectionListSection {
  readonly section = input.required<StoreSection>();

  protected readonly collections = computed(() => sampleCollections(settingText(this.section(), 'source'), settingNumber(this.section(), 'limit', 0)));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
