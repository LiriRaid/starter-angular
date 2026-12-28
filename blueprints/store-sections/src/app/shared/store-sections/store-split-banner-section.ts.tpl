import { ChangeDetectionStrategy, Component } from '@angular/core';

import { settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StoreLazy } from './store-image';
import { StoreFramedSection } from './store-framed-section';

/** Media franja de imagen y media de una frase grande; una debajo de otra en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-split-banner-section',
  imports: [StoreImageFraming, StoreLazy],
  template: `
    <div class="store-split-banner">
      @if (text('imageUrl')) {
        <img appStoreLazy
          saImageFraming
          [section]="section()"
          [image]="text('imageUrl')"
          [preview]="preview()"
          [device]="device()"
          (framingChange)="framingChange.emit($event)"
          [src]="sized(text('imageUrl'), 1200)"
          alt=""
        />
      }
      <p class="store-split-banner-text">{{ text('text') }}</p>
    </div>
  `,
  styles: `
    .store-split-banner {
      display: grid;
      grid-template-columns: repeat(2, minmax(0, 1fr));
      overflow: hidden;
      border-radius: 1rem;
      background: var(--store-soft);
    }

    .store-split-banner > img {
      width: 100%;
      height: 100%;
      min-height: 14rem;
      object-fit: cover;
    }

    .store-split-banner-text {
      align-self: center;
      padding: 2rem;
      font-size: var(--store-heading-size, var(--font-size-subtitle-2));
      font-weight: 700;
      line-height: 1.15;
    }

    @container store-section (width < 36rem) {
      .store-split-banner {
        grid-template-columns: minmax(0, 1fr);
      }

      .store-split-banner-text {
        padding: 1.25rem;
        font-size: var(--store-heading-size-mobile, min(var(--store-heading-size, var(--font-size-subtitle-2)), var(--font-size-subtitle-2)));
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreSplitBannerSection extends StoreFramedSection {
  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
