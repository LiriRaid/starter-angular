import { ChangeDetectionStrategy, Component, computed, input, inject } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { sampleCollections, settingNumber, settingText } from './section-content';
import { STORE_IMAGE, StoreLazy, StoreSet } from './store-image';

/** Colecciones o categorías con su foto y su nombre encima; tres por fila, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-collection-list-section',
  imports: [StoreLazy, StoreSet],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    <div class="store-grid store-collections" [attr.data-count]="collections().length" [style.--columns]="columns(3)" [style.--columns-mobile]="columns(2)">
      @for (collection of collections(); track $index) {
        <figure class="store-banner">
          <img appStoreLazy [appStoreSet]="collection.image" [src]="sized(collection.image, 640)" alt="" />
          <figcaption>{{ collection.name }}</figcaption>
        </figure>
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCollectionListSection {
  protected readonly sized = inject(STORE_IMAGE);
  readonly section = input.required<StoreSection>();

  protected readonly collections = computed(() =>
    sampleCollections(
      settingText(this.section(), 'source'),
      settingNumber(this.section(), 'limit', 0),
    ),
  );

  /** Con menos colecciones que columnas, cada una ocupa más: una sola llega a todo el ancho. */
  protected columns(most: number): number {
    return Math.max(1, Math.min(most, this.collections().length));
  }

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
