import { computed, signal } from '@angular/core';

export type CardDragPosition = 'before' | 'after';

/** Hacia dónde se acomodan las tarjetas: `y` (por defecto) apiladas en una columna, `x` una al lado de la otra. */
export type CardDragAxis = 'x' | 'y';

/**
 * Reordena tarjetas con el arrastre nativo del navegador. No es un servicio: el orden es estado de cada pantalla, así
 * que se crea una por componente (`new CardDragReorder(ids)`) y la plantilla usa sus señales y los eventos nativos
 * (`dragstart`, `dragover`, `dragleave`, `drop`, `dragend`). La tarjeta arrastrada nunca sale del DOM: el consumidor la
 * atenúa con `draggingId()`, y el navegador pinta el fantasma semitransparente que sigue al cursor. El asa arma
 * `draggable` solo mientras se mantiene presionada (`armHandle`), para que arrastrar un campo o un botón de la tarjeta
 * no la mueva por accidente.
 */
export class CardDragReorder {
  private readonly defaultOrder: readonly string[];
  private readonly axis: CardDragAxis;

  readonly order = signal<string[]>([]);
  /** La tarjeta cuya asa está presionada: solo esa lleva `draggable="true"`. */
  readonly armedId = signal<string | null>(null);
  /** La tarjeta que se arrastra, para atenuarla en su lugar. */
  readonly draggingId = signal<string | null>(null);
  /** La tarjeta que el cursor sobrevuela, para pintarle la línea de dónde cae. */
  readonly dragOverId = signal<string | null>(null);
  /** Si la línea va antes o después de la tarjeta sobrevolada, según la mitad donde está el cursor. */
  readonly dragOverPosition = signal<CardDragPosition>('before');

  readonly orderChanged = computed(() => this.order().join() !== this.defaultOrder.join());

  constructor(defaultOrder: readonly string[], options: { axis?: CardDragAxis } = {}) {
    this.defaultOrder = defaultOrder;
    this.axis = options.axis ?? 'y';
    this.order.set([...defaultOrder]);
  }

  reset(): void {
    this.order.set([...this.defaultOrder]);
  }

  armHandle(cardId: string): void {
    this.armedId.set(cardId);
  }

  onDragStart(cardId: string, event: DragEvent): void {
    this.draggingId.set(cardId);
    if (event.dataTransfer) {
      event.dataTransfer.effectAllowed = 'move';
      event.dataTransfer.setData('text/plain', cardId);
    }
  }

  onDragOver(cardId: string, event: DragEvent): void {
    if (!this.draggingId() || this.draggingId() === cardId) return;
    // Sin esto el navegador no deja soltar aquí.
    event.preventDefault();

    const rect = (event.currentTarget as HTMLElement).getBoundingClientRect();
    const inSecondHalf = this.axis === 'x' ? event.clientX - rect.left > rect.width / 2 : event.clientY - rect.top > rect.height / 2;
    this.dragOverPosition.set(inSecondHalf ? 'after' : 'before');
    this.dragOverId.set(cardId);
  }

  onDragLeave(cardId: string): void {
    if (this.dragOverId() === cardId) this.dragOverId.set(null);
  }

  onDrop(cardId: string, event: DragEvent): void {
    event.preventDefault();
    const sourceId = this.draggingId();
    const position = this.dragOverPosition();
    this.draggingId.set(null);
    this.dragOverId.set(null);
    if (!sourceId || sourceId === cardId) return;

    const order = [...this.order()];
    const fromIndex = order.indexOf(sourceId);
    if (fromIndex === -1) return;
    order.splice(fromIndex, 1);

    const targetIndex = order.indexOf(cardId);
    if (targetIndex === -1) return;
    order.splice(position === 'after' ? targetIndex + 1 : targetIndex, 0, sourceId);
    this.order.set(order);
  }

  /** Llega siempre al terminar el gesto, se haya soltado o no: limpia todo el estado visual. */
  onDragEnd(): void {
    this.draggingId.set(null);
    this.dragOverId.set(null);
    this.armedId.set(null);
  }
}
