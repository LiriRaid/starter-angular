import { ChangeDetectionStrategy, Component } from '@angular/core';

import { SaButton, SaIcon } from '@shared/components';
import { settingItems, settingNumber, settingParagraphs, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StoreLazy } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Columnas centradas con icono o imagen, título, texto y enlace, sueltas o en tarjetas; una debajo de otra en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-multicolumn-section',
  imports: [SaButton, SaIcon, StoreImageFraming, StoreLazy],
  template: `
    @if (text('heading')) {
      <h2 class="store-title is-centered">{{ text('heading') }}</h2>
    }
    @for (paragraph of paragraphs(); track $index) {
      <p class="store-body store-columns-intro">{{ paragraph }}</p>
    }
    <div class="store-grid" [style.--columns]="columns()" style="--columns-mobile: 1">
      @for (block of blocks(); track $index) {
        <div class="store-column" [class.is-card]="text('style') === 'card'">
          @if (block['icon']) {
            <span class="store-column-icon" aria-hidden="true"><sa-icon [name]="block['icon'] || ''" size="28" /></span>
          } @else if (block['imageUrl']) {
            <img appStoreLazy
              saImageFraming
              [section]="section()"
              [image]="block['imageUrl'] || ''"
              [frameKey]="frameKey('blocks', block, 'imageUrl')"
              [preview]="preview()"
              [device]="device()"
              (framingChange)="framingChange.emit($event)"
              [src]="sized(block['imageUrl']!, 640)"
              alt=""
            />
          }
          @if (block['title']) {
            <h3 class="store-column-title">{{ block['title'] }}</h3>
          }
          @if (block['body']) {
            <p class="store-body">{{ block['body'] }}</p>
          }
          @if (block['href']) {
            <sa-button
              styleClass="store-link"
              variant="text"
              [href]="block['href']"
              label="Ver más"
              trailingIcon="ArrowRight"
              trailingIconSize="14"
            />
          }
        </div>
      }
    </div>
  `,
  styles: `
    .store-columns-intro {
      text-align: center;
    }

    .store-column {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.5rem;
      text-align: center;
    }

    .store-column-icon {
      display: flex;
      width: 3.5rem;
      height: 3.5rem;
      align-items: center;
      justify-content: center;
      border-radius: 999px;
      color: var(--store-primary);
      background: var(--store-soft);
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
export class StoreMulticolumnSection extends StoreFramedSection {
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
