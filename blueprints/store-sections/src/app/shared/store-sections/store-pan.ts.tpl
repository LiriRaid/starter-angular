import { Directive, ElementRef, computed, inject, input } from '@angular/core';

/** Desde qué ancho ya no es un teléfono: el mismo corte que usan las secciones. */
const NARROW = 576;
/** Lo que hay que mover el dedo antes de tomarlo como arrastre, para no robar un toque en un botón. */
const SLACK = 5;

interface Drag {
  readonly pointer: number;
  readonly image: HTMLImageElement;
  readonly x: number;
  readonly y: number;
  readonly startX: number;
  readonly startY: number;
  readonly overflow: number;
  active: boolean;
}

/**
 * En un ancho de móvil, el visitante arrastra la foto recortada de una sección para ver el resto, por el eje que se eligió.
 * La página sigue bajando con el otro eje. En la vista previa no actúa: ahí el arrastre es el que guarda el encuadre.
 */
@Directive({
  selector: '[appStorePan]',
  host: {
    '[style.touch-action]': 'touch()',
    '(pointerdown)': 'start($event)',
    '(pointermove)': 'move($event)',
    '(pointerup)': 'end($event)',
    '(pointercancel)': 'end($event)',
  },
})
export class StorePan {
  readonly appStorePan = input('none');
  readonly preview = input(false);

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private drag: Drag | null = null;

  protected readonly touch = computed(() => {
    if (this.preview()) return null;
    return this.appStorePan() === 'x' ? 'pan-y' : this.appStorePan() === 'y' ? 'pan-x' : null;
  });

  protected start(event: PointerEvent): void {
    const element = this.host.nativeElement;
    const axis = this.appStorePan();
    if (this.preview() || (axis !== 'x' && axis !== 'y') || element.clientWidth >= NARROW) return;
    // La que se ve: puede haber otra, oculta, para otro ancho.
    const image = Array.from(element.querySelectorAll('img')).find((candidate) => candidate.offsetWidth > 0);
    if (!image?.naturalWidth || !image.naturalHeight) return;
    const width = image.offsetWidth;
    const height = image.offsetHeight;
    const zoom = Number(getComputedStyle(image).scale) || 1;
    const scale = Math.max(width / image.naturalWidth, height / image.naturalHeight) * zoom;
    const overflow = axis === 'x' ? image.naturalWidth * scale - width : image.naturalHeight * scale - height;
    if (overflow <= 0.5) return;
    const [startX = 50, startY = 50] = getComputedStyle(image).objectPosition.split(' ').map((part) => Number.parseFloat(part));
    this.drag = { pointer: event.pointerId, image, x: event.clientX, y: event.clientY, startX, startY, overflow, active: false };
  }

  protected move(event: PointerEvent): void {
    const drag = this.drag;
    if (!drag || drag.pointer !== event.pointerId) return;
    const across = this.appStorePan() === 'x';
    const delta = across ? event.clientX - drag.x : event.clientY - drag.y;
    if (!drag.active && Math.abs(delta) < SLACK) return;
    if (!drag.active) {
      // Sin captura el arrastre sigue mientras el dedo esté encima.
      try {
        this.host.nativeElement.setPointerCapture?.(event.pointerId);
      } catch {
        // El puntero ya no está activo.
      }
    }
    drag.active = true;
    const moved = (start: number): number => Math.max(0, Math.min(100, start - (delta / drag.overflow) * 100));
    const position = across ? `${moved(drag.startX)}% ${drag.startY}%` : `${drag.startX}% ${moved(drag.startY)}%`;
    drag.image.style.objectPosition = position;
    drag.image.style.transformOrigin = position;
  }

  protected end(event: PointerEvent): void {
    if (this.drag?.pointer === event.pointerId) this.drag = null;
  }
}
