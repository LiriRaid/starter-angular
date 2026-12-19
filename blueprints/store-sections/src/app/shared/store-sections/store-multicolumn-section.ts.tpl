import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingItems, settingNumber, settingParagraphs, settingText } from './section-content';

/** Columnas con imagen, título, texto y enlace, sueltas o en tarjetas; una debajo de otra en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-multicolumn-section',
  imports: [SaButton],
  template: `
    @if (text('heading')) {
      <h2 class="store-title">{{ text('heading') }}</h2>
    }
    @for (paragraph of paragraphs(); track $index) {
      <p class="store-body">{{ paragraph }}</p>
    }
    <div class="store-grid" [style.--columns]="columns()" style="--columns-mobile: 1">
      @for (block of blocks(); track $index) {
        <div class="store-column" [class.is-card]="text('style') === 'card'">
          @if (block['imageUrl']) {
            <img [src]="block['imageUrl']" alt="" />
          }
          @if (block['title']) {
            <h3 class="store-column-title">{{ block['title'] }}</h3>
          }
          @if (block['body']) {
            <p class="store-body">{{ block['body'] }}</p>
          }
          @if (block['href']) {
            <sa-button styleClass="store-link" variant="text" [href]="block['href']" label="Ver más" trailingIcon="ArrowRight" trailingIconSize="14" />
          }
        </div>
      }
    </div>
  `,
  styles: `
    .store-column {
      display: flex;
      flex-direction: column;
      gap: 0.5rem;
    }

    .store-column.is-card {
      padding: 1rem;
      border: 1px solid var(--store-border);
      border-radius: 1rem;
      background: var(--store-card);
    }

    .store-column img {
      width: 100%;
      aspect-ratio: 16 / 10;
      border-radius: 0.75rem;
      object-fit: cover;
    }

    .store-column-title {
      font-weight: 700;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreMulticolumnSection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }

  protected blocks() {
    return settingItems(this.section(), 'blocks');
  }

  protected columns(): number {
    return settingNumber(this.section(), 'columns', 3);
  }
}
