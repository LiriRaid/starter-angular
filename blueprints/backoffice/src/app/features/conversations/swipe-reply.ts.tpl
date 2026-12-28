import { Directive, ElementRef, inject, output } from '@angular/core';

/** Cuánto hay que arrastrar la fila para citar su mensaje. */
const DISTANCE = 60;

/**
 * Arrastrar la fila de un mensaje (avatar y burbuja) la cita, como el botón «Responder». Las de la tienda van a la
 * derecha de la pantalla, así que se arrastran hacia la izquierda (`is-ours`); las del cliente, hacia la derecha.
 */
@Directive({
  selector: '[appSwipeReply]',
  host: {
    '(pointerdown)': 'start($event)',
    '(pointermove)': 'move($event)',
    '(pointerup)': 'end($event)',
    '(pointercancel)': 'reset()',
    '(pointerleave)': 'reset()',
  },
})
export class SwipeReply {
  private readonly element = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
  readonly swiped = output({ alias: 'appSwipeReply' });
  private from: { readonly x: number; readonly y: number } | null = null;

  protected start(event: PointerEvent): void {
    // Los enlaces y botones de la burbuja siguen siendo suyos.
    if (event.button !== 0 || (event.target as Element).closest('a, button, img')) return;
    this.from = { x: event.clientX, y: event.clientY };
  }

  protected move(event: PointerEvent): void {
    if (!this.from) return;
    const dx = this.distance(event);
    if (Math.abs(event.clientY - this.from.y) > dx) return;
    this.element.style.transform = `translateX(${this.sign() * Math.min(dx, DISTANCE + 20)}px)`;
  }

  protected end(event: PointerEvent): void {
    if (this.from && this.distance(event) >= DISTANCE && Math.abs(event.clientY - this.from.y) < DISTANCE) this.swiped.emit();
    this.reset();
  }

  protected reset(): void {
    this.from = null;
    this.element.style.transform = '';
  }

  private sign(): 1 | -1 {
    return this.element.classList.contains('is-ours') ? -1 : 1;
  }

  /** Lo arrastrado hacia el lado que cuenta; nunca negativo. */
  private distance(event: PointerEvent): number {
    return this.from ? Math.max(0, this.sign() * (event.clientX - this.from.x)) : 0;
  }
}
