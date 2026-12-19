import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingNumber, settingParagraphs, settingText } from './section-content';

/** Una imagen de borde a borde con un velo y el texto en cualquiera de sus nueve posiciones. */
@Component({
  selector: '__PREFIX__-store-image-banner-section',
  imports: [SaButton],
  template: `
    <div class="store-image-banner" [attr.data-height]="text('height')" [attr.data-position]="text('contentPosition')">
      @if (text('imageUrl')) {
        <img [src]="text('imageUrl')" alt="" />
      }
      <div class="store-image-banner-veil" [style.opacity]="overlay()"></div>
      <div class="store-image-banner-content">
        @if (text('heading')) {
          <h2 class="store-heading">{{ text('heading') }}</h2>
        }
        @for (paragraph of paragraphs(); track $index) {
          <p class="store-body">{{ paragraph }}</p>
        }
        @if (text('buttonLabel') && text('buttonHref')) {
          <sa-button styleClass="store-button is-light" [href]="text('buttonHref')" [label]="text('buttonLabel')" />
        }
      </div>
    </div>
  `,
  styles: `
    .store-image-banner {
      position: relative;
      display: flex;
      overflow: hidden;
      min-height: 18rem;
      align-items: center;
      justify-content: center;
      border-radius: 1rem;
      color: #fff;
      background: #2b2824;
    }

    .store-image-banner[data-height='small'] {
      min-height: 12rem;
    }

    .store-image-banner[data-height='large'] {
      min-height: 26rem;
    }

    .store-image-banner[data-position^='top-'] {
      align-items: flex-start;
    }

    .store-image-banner[data-position^='bottom-'] {
      align-items: flex-end;
    }

    .store-image-banner[data-position$='left'] {
      justify-content: flex-start;
    }

    .store-image-banner[data-position$='right'] {
      justify-content: flex-end;
    }

    .store-image-banner > img,
    .store-image-banner-veil {
      position: absolute;
      inset: 0;
      width: 100%;
      height: 100%;
    }

    .store-image-banner > img {
      object-fit: cover;
    }

    .store-image-banner-veil {
      background: #000;
    }

    .store-image-banner-content {
      position: relative;
      display: flex;
      max-width: 32rem;
      flex-direction: column;
      align-items: center;
      gap: 0.5rem;
      padding: 2rem 1.5rem;
      text-align: center;
    }

    .store-image-banner[data-position$='left'] .store-image-banner-content {
      align-items: flex-start;
      text-align: left;
    }

    .store-image-banner[data-position$='right'] .store-image-banner-content {
      align-items: flex-end;
      text-align: right;
    }

    .store-image-banner .store-body {
      color: rgb(255 255 255 / 0.85);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreImageBannerSection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }

  /** El velo sobre la imagen, de 0 a 0.8. */
  protected overlay(): number {
    return settingNumber(this.section(), 'overlay', 0) / 100;
  }
}
