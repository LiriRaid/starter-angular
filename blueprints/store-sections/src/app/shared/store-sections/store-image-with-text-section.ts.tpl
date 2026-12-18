import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { settingParagraphs, settingText } from './section-content';

/** Una imagen junto a un bloque de texto, a la izquierda o a la derecha; una debajo de otro en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-image-with-text-section',
  template: `
    <div class="store-split" [class.is-reversed]="text('imagePosition') === 'right'">
      @if (text('imageUrl')) {
        <img [src]="text('imageUrl')" [alt]="text('imageAlt')" />
      }
      <div class="store-text">
        @if (text('eyebrow')) {
          <p class="store-eyebrow">{{ text('eyebrow') }}</p>
        }
        @if (text('heading')) {
          <h2 class="store-heading">{{ text('heading') }}</h2>
        }
        @for (paragraph of paragraphs(); track $index) {
          <p class="store-body">{{ paragraph }}</p>
        }
        @if (text('buttonLabel') && text('buttonHref')) {
          <a class="store-button self-start" [href]="text('buttonHref')">{{ text('buttonLabel') }}</a>
        }
      </div>
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreImageWithTextSection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }
}
