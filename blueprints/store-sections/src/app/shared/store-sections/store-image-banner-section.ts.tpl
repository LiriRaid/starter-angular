import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import type { ImageFocus, StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingNumber, settingParagraphs, settingText } from './section-content';

/** Una imagen de borde a borde con un velo y el texto en cualquiera de sus nueve posiciones. */
@Component({
  selector: '__PREFIX__-store-image-banner-section',
  imports: [SaButton],
  template: `
    <div class="store-image-banner" [class.is-framing]="preview()" [attr.data-height]="text('height')" [attr.data-position]="text('contentPosition')" [attr.tabindex]="preview() ? 0 : null" [attr.aria-label]="preview() ? 'Ajustar encuadre de la imagen con las flechas del teclado o arrastrando' : null" (pointerdown)="startDrag($event)" (pointermove)="moveDrag($event)" (pointerup)="endDrag($event)" (pointercancel)="endDrag($event)" (lostpointercapture)="endDrag($event)" (keydown)="onKeydown($event)">
      @if (text('imageUrl')) {
        <img [src]="text('imageUrl')" alt="" [style.--frame-desktop]="position('desktop')" [style.--frame-mobile]="position('mobile')" draggable="false" />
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

    .store-image-banner.is-framing { cursor: grab; }
    .store-image-banner.is-framing:active { cursor: grabbing; }
    .store-image-banner.is-framing:focus-visible { outline: 2px solid var(--sa-primary-color); outline-offset: 2px; }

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
      object-position: var(--frame-desktop, 50% 50%);
    }

    @container store-section (width < 36rem) {
      .store-image-banner > img { object-position: var(--frame-mobile, 50% 50%); }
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
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  private drag: { readonly pointer: number; readonly x: number; readonly y: number; readonly focus: ImageFocus; readonly overflowX: number; readonly overflowY: number } | null = null;

  protected position(device: 'desktop' | 'mobile'): string {
    const focus = this.section().framing?.[this.text('imageUrl')]?.[device] ?? { x: 50, y: 50 };
    return `${focus.x}% ${focus.y}%`;
  }

  protected startDrag(event: PointerEvent): void {
    if (!this.preview() || event.button !== 0 || !this.text('imageUrl') || (event.target instanceof Element && event.target.closest('button, a, input'))) return;
    const target = event.currentTarget as HTMLElement;
    const rect = target.getBoundingClientRect();
    const image = target.querySelector('img');
    if (!rect.width || !rect.height || !image?.naturalWidth || !image.naturalHeight) return;
    const scale = Math.max(rect.width / image.naturalWidth, rect.height / image.naturalHeight);
    this.drag = { pointer: event.pointerId, x: event.clientX, y: event.clientY, focus: this.section().framing?.[this.text('imageUrl')]?.[this.device()] ?? { x: 50, y: 50 }, overflowX: image.naturalWidth * scale - rect.width, overflowY: image.naturalHeight * scale - rect.height };
    target.setPointerCapture(event.pointerId);
    event.preventDefault();
  }

  protected moveDrag(event: PointerEvent): void {
    const drag = this.drag;
    if (!drag || drag.pointer !== event.pointerId) return;
    this.framingChange.emit({ image: this.text('imageUrl'), focus: { x: drag.overflowX > 0 ? drag.focus.x - (event.clientX - drag.x) / drag.overflowX * 100 : drag.focus.x, y: drag.overflowY > 0 ? drag.focus.y - (event.clientY - drag.y) / drag.overflowY * 100 : drag.focus.y } });
  }

  protected endDrag(event: PointerEvent): void {
    if (this.drag?.pointer === event.pointerId) this.drag = null;
  }

  protected onKeydown(event: KeyboardEvent): void {
    if (!this.preview() || event.target !== event.currentTarget || !this.text('imageUrl')) return;
    const movement: Record<string, ImageFocus> = { ArrowLeft: { x: -1, y: 0 }, ArrowRight: { x: 1, y: 0 }, ArrowUp: { x: 0, y: -1 }, ArrowDown: { x: 0, y: 1 } };
    const delta = movement[event.key];
    if (!delta) return;
    event.preventDefault();
    const focus = this.section().framing?.[this.text('imageUrl')]?.[this.device()] ?? { x: 50, y: 50 };
    this.framingChange.emit({ image: this.text('imageUrl'), focus: { x: focus.x + delta.x, y: focus.y + delta.y } });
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
