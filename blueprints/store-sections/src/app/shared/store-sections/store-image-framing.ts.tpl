import { Directive, ElementRef, inject, input, output } from '@angular/core';
import type { ImageFocus, StoreSection } from '@shared/store-design/store-design';
import { framingDragMovement, framingKeyMovement, framingPosition } from './image-framing';

/** Ajuste de una imagen recortada en la vista previa, con ratón o teclado. */
@Directive({
  selector: 'img[saImageFraming]',
  host: {
    '[class.is-framing]': 'preview()',
    '[attr.tabindex]': 'preview() && image() ? 0 : null',
    '[attr.aria-label]':
      "preview() ? 'Ajustar encuadre de la imagen con las flechas del teclado o arrastrando' : null",
    '[style.--frame-desktop]': "position('desktop')",
    '[style.--frame-mobile]': "position('mobile')",
    '[attr.draggable]': 'preview() ? false : null',
    '(pointerdown)': 'startDrag($event)',
    '(pointermove)': 'moveDrag($event)',
    '(pointerup)': 'endDrag($event)',
    '(pointercancel)': 'endDrag($event)',
    '(lostpointercapture)': 'endDrag($event)',
    '(keydown)': 'onKeydown($event)',
  },
})
export class StoreImageFraming {
  private readonly host = inject<ElementRef<HTMLImageElement>>(ElementRef);
  readonly section = input.required<StoreSection>();
  readonly image = input.required<string>();
  readonly frameKey = input('');
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  private drag: {
    pointer: number;
    x: number;
    y: number;
    focus: ImageFocus;
    overflowX: number;
    overflowY: number;
  } | null = null;

  private key(): string {
    return this.frameKey() || this.image();
  }
  private focus(device: 'desktop' | 'mobile'): ImageFocus {
    return (
      this.section().framing?.[this.key()]?.[device] ??
      this.section().framing?.[this.image()]?.[device] ?? { x: 50, y: 50 }
    );
  }

  protected position(device: 'desktop' | 'mobile'): string {
    return framingPosition(this.focus(device));
  }
  protected startDrag(event: PointerEvent): void {
    const image = this.host.nativeElement;
    if (
      !this.preview() ||
      event.button !== 0 ||
      !this.image() ||
      !image.naturalWidth ||
      !image.naturalHeight
    )
      return;
    const zoom = Number(getComputedStyle(image).scale) || 1;
    const shown = image.getBoundingClientRect();
    if (!shown.width || !shown.height) return;
    const rect = { width: shown.width / zoom, height: shown.height / zoom };
    const scale = Math.max(rect.width / image.naturalWidth, rect.height / image.naturalHeight) * zoom;
    this.drag = {
      pointer: event.pointerId,
      x: event.clientX,
      y: event.clientY,
      focus: this.focus(this.device()),
      overflowX: image.naturalWidth * scale - rect.width,
      overflowY: image.naturalHeight * scale - rect.height,
    };
    image.setPointerCapture(event.pointerId);
    event.preventDefault();
  }
  protected moveDrag(event: PointerEvent): void {
    const drag = this.drag;
    if (!drag || drag.pointer !== event.pointerId) return;
    this.framingChange.emit({
      image: this.key(),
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
    if (!this.preview() || !this.image()) return;
    const focus = this.focus(this.device());
    const moved = framingKeyMovement(focus, event.key);
    if (!moved) return;
    event.preventDefault();
    this.framingChange.emit({ image: this.key(), focus: moved });
  }
}
