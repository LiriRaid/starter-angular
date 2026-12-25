import { computed, signal } from '@angular/core';

export type CardDragPosition = 'before' | 'after';

/** Hacia dónde se acomodan las tarjetas: `y` (por defecto) apiladas en una columna, `x` una al lado de la otra. */
export type CardDragAxis = 'x' | 'y';

/**
 * El fantasma que sigue al cursor: un clon de la tarjeta (`[data-drag-ghost]` dentro del slot que se arrastra), del
 * mismo ancho y tomado desde el punto donde se agarró. Sin él, el navegador fotografía la caja del slot tal como se ve
 * en pantalla y se lleva también lo que se pinta encima o alrededor (las tarjetas vecinas, la línea de dónde cae). El
 * clon vive fuera de la vista solo hasta que el navegador toma la imagen.
 */
function setCardGhost(event: DragEvent): void {
  const slot = event.currentTarget instanceof HTMLElement ? event.currentTarget : null;
  const card = slot?.matches('[data-drag-ghost]')
    ? slot
    : slot?.querySelector<HTMLElement>('[data-drag-ghost]');
  if (!card || !event.dataTransfer || typeof event.dataTransfer.setDragImage !== 'function') return;

  const rect = card.getBoundingClientRect();
  const ghost = card.cloneNode(true) as HTMLElement;
  // El clon no debe repetir los id de la tarjeta (ni las etiquetas que apuntan a ellos) mientras vive en el documento.
  for (const element of [ghost, ...Array.from(ghost.querySelectorAll('[id], [for]'))]) {
    element.removeAttribute('id');
    element.removeAttribute('for');
  }
  ghost.style.position = 'fixed';
  ghost.style.top = '-10000px';
  ghost.style.left = '0';
  ghost.style.width = `${rect.width}px`;
  ghost.style.transform = 'none';
  ghost.style.pointerEvents = 'none';
  document.body.appendChild(ghost);
  event.dataTransfer.setDragImage(ghost, event.clientX - rect.left, event.clientY - rect.top);
  setTimeout(() => ghost.remove());
}

/** Devuelve el foco al asa (`.store-section-grip`) de un slot cuando ya se pintó en su lugar nuevo. */
export function focusGrip(root: HTMLElement, slot: string): void {
  setTimeout(() =>
    root.ownerDocument.querySelector<HTMLElement>(`${slot} .store-section-grip`)?.focus(),
  );
}

function slotOf(event: Event | undefined): HTMLElement | null {
  const target = event?.currentTarget;
  return target instanceof Element ? target.closest<HTMLElement>('[draggable]') : null;
}

function setSlotDraggable(event: Event | undefined, value: boolean): void {
  const slot = slotOf(event);
  if (slot) slot.draggable = value;
}

/**
 * Reordena tarjetas con el arrastre nativo del navegador. No es un servicio: el orden es estado de cada pantalla, así
 * que se crea una por componente (`new CardDragReorder(ids)`) y la plantilla usa sus señales y los eventos nativos
 * (`dragstart`, `dragover`, `dragleave`, `drop`, `dragend`). La tarjeta arrastrada nunca sale del DOM: el consumidor la
 * atenúa con `draggingId()`, y el fantasma que sigue al cursor es un clon de la tarjeta (`data-drag-ghost`). El asa arma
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

  /**
   * Con el evento del asa, el slot (el ancestro con `draggable`) queda arrastrable en el acto: si el ratón se mueve antes
   * de que Angular pinte el `[draggable]`, el gesto igual arranca. El binding llega después al mismo valor.
   */
  armHandle(cardId: string, event?: Event): void {
    this.armedId.set(cardId);
    setSlotDraggable(event, true);
    // Soltar el ratón fuera del asa, sin arrastrar, también desarma (durante un arrastre no llega: lo hace `dragend`).
    const slot = slotOf(event);
    if (typeof document !== 'undefined') {
      document.addEventListener(
        'mouseup',
        () => {
          if (this.armedId() === cardId) this.armedId.set(null);
          if (slot) slot.draggable = false;
        },
        { once: true },
      );
    }
  }

  disarm(event?: Event): void {
    this.armedId.set(null);
    setSlotDraggable(event, false);
  }

  onDragStart(cardId: string, event: DragEvent): void {
    this.draggingId.set(cardId);
    if (event.dataTransfer) {
      event.dataTransfer.effectAllowed = 'move';
      event.dataTransfer.setData('text/plain', cardId);
      setCardGhost(event);
    }
  }

  /** Mueve una tarjeta un lugar (el teclado del asa); `false` si ya está en el extremo. */
  move(cardId: string, delta: -1 | 1): boolean {
    const order = [...this.order()];
    const from = order.indexOf(cardId);
    const to = from + delta;
    if (from === -1 || to < 0 || to >= order.length) return false;
    order.splice(from, 1);
    order.splice(to, 0, cardId);
    this.order.set(order);
    return true;
  }

  onDragOver(cardId: string, event: DragEvent): void {
    if (!this.draggingId() || this.draggingId() === cardId) return;
    // Sin esto el navegador no deja soltar aquí.
    event.preventDefault();

    const rect = (event.currentTarget as HTMLElement).getBoundingClientRect();
    const inSecondHalf =
      this.axis === 'x'
        ? event.clientX - rect.left > rect.width / 2
        : event.clientY - rect.top > rect.height / 2;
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
  onDragEnd(event?: Event): void {
    this.draggingId.set(null);
    this.dragOverId.set(null);
    this.disarm(event);
  }
}
