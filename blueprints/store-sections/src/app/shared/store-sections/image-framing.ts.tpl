import type { ImageFocus } from '@shared/store-design/store-design';

/** La posición CSS correspondiente a un punto focal. */
export function framingPosition(focus: ImageFocus): string {
  return `${focus.x}% ${focus.y}%`;
}

/** Desplaza el encuadre con las flechas; otras teclas se dejan al navegador. */
export function framingKeyMovement(focus: ImageFocus, key: string): ImageFocus | null {
  const movement: Record<string, ImageFocus> = {
    ArrowLeft: { x: -1, y: 0 },
    ArrowRight: { x: 1, y: 0 },
    ArrowUp: { x: 0, y: -1 },
    ArrowDown: { x: 0, y: 1 },
  };
  const delta = movement[key];
  return delta ? { x: focus.x + delta.x, y: focus.y + delta.y } : null;
}

/** Convierte el arrastre en porcentajes del área que queda fuera del marco. */
export function framingDragMovement(
  focus: ImageFocus,
  dx: number,
  dy: number,
  overflowX: number,
  overflowY: number,
): ImageFocus {
  return {
    x: overflowX > 0 ? focus.x - (dx / overflowX) * 100 : focus.x,
    y: overflowY > 0 ? focus.y - (dy / overflowY) * 100 : focus.y,
  };
}
