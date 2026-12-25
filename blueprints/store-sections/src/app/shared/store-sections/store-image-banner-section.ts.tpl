import { ChangeDetectionStrategy, Component } from '@angular/core';

import type { ImageFocus } from '@shared/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingNumber, settingParagraphs, settingText } from './section-content';
import { StorePan } from './store-pan';
import { framingDragMovement, framingKeyMovement, framingPosition } from './image-framing';
import { StoreFramedSection } from './store-framed-section';

/** Una imagen de borde a borde con un velo y el texto en cualquiera de sus nueve posiciones. */
@Component({
  selector: '__PREFIX__-store-image-banner-section',
  imports: [SaButton, StorePan],
  template: `
    <div
      class="store-image-banner"
      [appStorePan]="text('pan')"
      [preview]="preview()"
      [attr.data-narrow]="text('mobileImageUrl') ? '' : null"
      [class.is-framing]="preview()"
      [attr.data-height]="text('height')"
      [attr.data-position]="text('contentPosition')"
      [attr.tabindex]="preview() ? 0 : null"
      [attr.aria-label]="
        preview() ? 'Ajustar encuadre de la imagen con las flechas del teclado o arrastrando' : null
      "
      (pointerdown)="startDrag($event)"
      (pointermove)="moveDrag($event)"
      (pointerup)="endDrag($event)"
      (pointercancel)="endDrag($event)"
      (lostpointercapture)="endDrag($event)"
      (keydown)="onKeydown($event)"
    >
      @if (text('imageUrl')) {
        <img
          [src]="sized(text('imageUrl'), 1920)"
          alt=""
          [style.--frame-desktop]="position('desktop')"
          [style.--frame-mobile]="position('mobile')"
          [class.is-wide]="!!text('mobileImageUrl')"
          draggable="false"
        />
      }
      @if (text('mobileImageUrl')) {
        <img class="is-narrow" [src]="sized(text('mobileImageUrl'), 828)" [style.--frame-desktop]="position('desktop')" [style.--frame-mobile]="position('mobile')" alt="" loading="lazy" draggable="false" />
      }
      <div class="store-image-banner-veil" [style.opacity]="overlay()"></div>
      <div class="store-image-banner-content">
        @if (text('heading')) {
          <h2 class="store-heading text-caption-2-regular">{{ text('heading') }}</h2>
        }
        @for (paragraph of paragraphs(); track $index) {
          <p class="store-body">{{ paragraph }}</p>
        }
        @if (text('buttonLabel') && text('buttonHref')) {
          <sa-button
            styleClass="store-button is-light"
            [href]="text('buttonHref')"
            [label]="text('buttonLabel')"
          />
        }
      </div>
    </div>
  `,
  styles: `
    .store-image-banner {
      position: relative;
      display: flex;
      /* La altura sale del ancho, como en la vista previa; clip (y no hidden) deja que un texto largo la agrande. */
      overflow: clip;
      aspect-ratio: 6 / 1;
      align-items: center;
      justify-content: center;
      border-radius: 1rem;
      color: var(--store-chosen-text, #fff);
      background: #2b2824;
    }

    .store-image-banner.is-framing {
      cursor: grab;
    }
    .store-image-banner.is-framing:active {
      cursor: grabbing;
    }
    .store-image-banner.is-framing:focus-visible {
      outline: 2px solid var(--sa-primary-color);
      outline-offset: 2px;
    }

    /* Un alto mínimo para el texto en pantallas angostas, sin atar la caja. */
    .store-image-banner::after {
      content: '';
      min-height: 12rem;
    }

    .store-image-banner[data-height='small'] {
      aspect-ratio: 8 / 1;
    }

    .store-image-banner[data-height='small']::after {
      min-height: 9rem;
    }

    .store-image-banner[data-height='large'] {
      aspect-ratio: 4 / 1;
    }

    .store-image-banner[data-height='large']::after {
      min-height: 18rem;
    }

    @container store-section (width < 36rem) {
      .store-image-banner[data-narrow],
      .store-image-banner[data-narrow][data-height] {
        aspect-ratio: 4 / 5;
      }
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
      object-position: var(--frame-desktop, 50% 50%);
    }

    @container store-section (width < 36rem) {
      .store-image-banner > img {
        object-position: var(--frame-mobile, 50% 50%);
      }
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
      color: color-mix(in srgb, var(--store-chosen-text, #fff) 85%, transparent);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreImageBannerSection extends StoreFramedSection {
  private drag: {
    readonly pointer: number;
    readonly x: number;
    readonly y: number;
    readonly focus: ImageFocus;
    readonly overflowX: number;
    readonly overflowY: number;
  } | null = null;

  protected position(device: 'desktop' | 'mobile'): string {
    const focus = this.section().framing?.[this.text('imageUrl')]?.[device] ?? { x: 50, y: 50 };
    return framingPosition(focus);
  }

  protected startDrag(event: PointerEvent): void {
    if (
      !this.preview() ||
      event.button !== 0 ||
      !this.text('imageUrl') ||
      (event.target instanceof Element && event.target.closest('button, a, input'))
    )
      return;
    const target = event.currentTarget as HTMLElement;
    const rect = target.getBoundingClientRect();
    const image = Array.from(target.querySelectorAll('img')).find((candidate) => candidate.offsetWidth > 0) ?? target.querySelector('img');
    if (!rect.width || !rect.height || !image?.naturalWidth || !image.naturalHeight) return;
    const zoom = Number(getComputedStyle(image).scale) || 1;
    const scale = Math.max(rect.width / image.naturalWidth, rect.height / image.naturalHeight) * zoom;
    this.drag = {
      pointer: event.pointerId,
      x: event.clientX,
      y: event.clientY,
      focus: this.section().framing?.[this.text('imageUrl')]?.[this.device()] ?? { x: 50, y: 50 },
      overflowX: image.naturalWidth * scale - rect.width,
      overflowY: image.naturalHeight * scale - rect.height,
    };
    target.setPointerCapture(event.pointerId);
    event.preventDefault();
  }

  protected moveDrag(event: PointerEvent): void {
    const drag = this.drag;
    if (!drag || drag.pointer !== event.pointerId) return;
    this.framingChange.emit({
      image: this.text('imageUrl'),
      focus: framingDragMovement(
        drag.focus,
        event.clientX - drag.x,
        event.clientY - drag.y,
        drag.overflowX,
        drag.overflowY,
      ),
    });
  }

  protected endDrag(event: PointerEvent): void {
    if (this.drag?.pointer === event.pointerId) this.drag = null;
  }

  protected onKeydown(event: KeyboardEvent): void {
    if (!this.preview() || event.target !== event.currentTarget || !this.text('imageUrl')) return;
    const focus = this.section().framing?.[this.text('imageUrl')]?.[this.device()] ?? {
      x: 50,
      y: 50,
    };
    const moved = framingKeyMovement(focus, event.key);
    if (!moved) return;
    event.preventDefault();
    this.framingChange.emit({ image: this.text('imageUrl'), focus: moved });
  }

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
