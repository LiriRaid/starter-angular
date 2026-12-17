import { CardDragReorder } from './card-drag-reorder';

/** Una tarjeta de 200×100 en (100, 0): la mitad horizontal está en x=200 y la vertical en y=50. */
function dragEvent(clientX: number, clientY: number): DragEvent {
  return { clientX, clientY, preventDefault: vi.fn(), currentTarget: { getBoundingClientRect: () => ({ left: 100, top: 0, width: 200, height: 100 }) } } as unknown as DragEvent;
}

describe('CardDragReorder', () => {
  describe('eje vertical (por defecto): tarjetas apiladas', () => {
    it('suelta antes de la tarjeta si el cursor está en su mitad de arriba y después si está abajo', () => {
      const drag = new CardDragReorder(['a', 'b', 'c']);
      drag.onDragStart('a', dragEvent(0, 0));

      drag.onDragOver('b', dragEvent(150, 20));
      expect(drag.dragOverPosition()).toBe('before');

      drag.onDragOver('b', dragEvent(150, 80));
      expect(drag.dragOverPosition()).toBe('after');
    });

    it('el movimiento horizontal del cursor no cambia nada en el eje vertical', () => {
      const drag = new CardDragReorder(['a', 'b']);
      drag.onDragStart('a', dragEvent(0, 0));

      drag.onDragOver('b', dragEvent(290, 20));

      expect(drag.dragOverPosition()).toBe('before');
    });

    it('arrastrar una tarjeta debajo de otra la deja después de ella', () => {
      const drag = new CardDragReorder(['a', 'b', 'c']);
      drag.onDragStart('a', dragEvent(0, 0));
      drag.onDragOver('c', dragEvent(150, 80));

      drag.onDrop('c', dragEvent(150, 80));

      expect(drag.order()).toEqual(['b', 'c', 'a']);
    });
  });

  describe('eje horizontal: tarjetas en una cuadrícula', () => {
    it('suelta antes si el cursor está en la mitad izquierda y después si está en la derecha, sin importar la altura', () => {
      const drag = new CardDragReorder(['a', 'b', 'c'], { axis: 'x' });
      drag.onDragStart('a', dragEvent(0, 0));

      drag.onDragOver('b', dragEvent(120, 90));
      expect(drag.dragOverPosition()).toBe('before');

      drag.onDragOver('b', dragEvent(280, 5));
      expect(drag.dragOverPosition()).toBe('after');
    });

    it('arrastrarla a la izquierda de otra la deja antes de ella', () => {
      const drag = new CardDragReorder(['a', 'b', 'c'], { axis: 'x' });
      drag.onDragStart('c', dragEvent(0, 0));
      drag.onDragOver('b', dragEvent(110, 50));

      drag.onDrop('b', dragEvent(110, 50));

      expect(drag.order()).toEqual(['a', 'c', 'b']);
    });
  });

  it('no deja soltar sobre la misma tarjeta ni sin un arrastre en curso', () => {
    const drag = new CardDragReorder(['a', 'b']);
    const over = dragEvent(150, 50);
    drag.onDragOver('b', over);
    expect(over.preventDefault).not.toHaveBeenCalled();

    drag.onDragStart('a', dragEvent(0, 0));
    drag.onDrop('a', dragEvent(150, 50));

    expect(drag.order()).toEqual(['a', 'b']);
  });

  it('al terminar el gesto limpia el estado visual del arrastre', () => {
    const drag = new CardDragReorder(['a', 'b']);
    drag.armHandle('a');
    drag.onDragStart('a', dragEvent(0, 0));
    drag.onDragOver('b', dragEvent(150, 80));

    drag.onDragEnd();

    expect(drag.armedId()).toBeNull();
    expect(drag.draggingId()).toBeNull();
    expect(drag.dragOverId()).toBeNull();
  });

  it('sigue el orden que le dan desde afuera y vuelve al de fábrica con reset', () => {
    const drag = new CardDragReorder(['a', 'b']);
    drag.order.set(['b', 'a']);
    expect(drag.orderChanged()).toBe(true);
    drag.reset();
    expect(drag.order()).toEqual(['a', 'b']);
  });
});
