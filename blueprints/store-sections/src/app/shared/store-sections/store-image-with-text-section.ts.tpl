import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import type { ImageFocus, StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingParagraphs, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';

/** Una imagen junto a un bloque de texto, a la izquierda o a la derecha; una debajo de otro en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-image-with-text-section',
  imports: [SaButton, StoreImageFraming],
  template: `
    <div class="store-split" [class.is-reversed]="text('imagePosition') === 'right'">
      @if (text('imageUrl')) {
        <img storeImageFraming [section]="section()" [image]="text('imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="text('imageUrl')" [alt]="text('imageAlt')" />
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
          <sa-button class="self-start" styleClass="store-button" [href]="text('buttonHref')" [label]="text('buttonLabel')" />
        }
      </div>
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreImageWithTextSection {
  readonly section = input.required<StoreSection>();
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }
}
