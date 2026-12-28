import { ChangeDetectionStrategy, Component } from '@angular/core';

import { SaButton } from '@shared/components';
import { settingParagraphs, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StorePan } from './store-pan';
import { StoreLazy } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Una imagen junto a un bloque de texto, a la izquierda o a la derecha; una debajo de otro en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-image-with-text-section',
  imports: [SaButton, StoreImageFraming, StorePan, StoreLazy],
  template: `
    <div class="store-split is-photo" [class.is-reversed]="text('imagePosition') === 'right'">
      <div class="store-frame" [appStorePan]="text('pan')" [preview]="preview()">
      @if (text('imageUrl')) {
        <img appStoreLazy
          [class.is-wide]="!!text('mobileImageUrl')"
          saImageFraming
          [section]="section()"
          [image]="text('imageUrl')"
          [preview]="preview()"
          [device]="device()"
          (framingChange)="framingChange.emit($event)"
          [src]="sized(text('imageUrl'), 1200)"
          [alt]="text('imageAlt')"
        />
      }
      @if (text('mobileImageUrl')) {
        <img class="is-narrow" saImageFraming [section]="section()" [image]="text('imageUrl')" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="sized(text('mobileImageUrl'), 828)" [alt]="text('imageAlt')" loading="lazy" />
      }
      </div>
      <div class="store-text">
        @if (text('eyebrow')) {
          <p class="store-eyebrow">{{ text('eyebrow') }}</p>
        }
        @if (text('heading')) {
          <h2 class="store-heading text-caption-2-regular">{{ text('heading') }}</h2>
        }
        @for (paragraph of paragraphs(); track $index) {
          <p class="store-body">{{ paragraph }}</p>
        }
        @if (text('buttonLabel') && text('buttonHref')) {
          <sa-button
            class="self-start"
            styleClass="store-button"
            [href]="text('buttonHref')"
            [label]="text('buttonLabel')"
          />
        }
      </div>
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreImageWithTextSection extends StoreFramedSection {
  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }
}
