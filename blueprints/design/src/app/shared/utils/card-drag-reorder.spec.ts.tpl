import { CardDragReorder } from './card-drag-reorder';

/** Una tarjeta de 200×100 en (100, 0): la mitad horizontal está en x=200 y la vertical en y=50. */
function dragEvent(clientX: number, clientY: number): DragEvent {
  return {
    clientX,
    clientY,
    preventDefault: vi.fn(),
    currentTarget: {
      getBoundingClientRect: () => ({ left: 100, top: 0, width: 200, height: 100 }),
    },
  } as unknown as DragEvent;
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

  describe('fantasma', () => {
    afterEach(() => document.body.replaceChildren());

    /** Un slot con dos tarjetas: la marcada con `data-drag-ghost` es la que se arrastra. */
    function slotEvent(): {
      event: DragEvent;
      card: HTMLElement;
      setDragImage: ReturnType<typeof vi.fn>;
    } {
      const slot = document.createElement('div');
      slot.innerHTML =
        '<div class="drop-line"></div><article data-drag-ghost><h3>Texto</h3><label for="f-a">Título</label><input id="f-a" /></article>';
      document.body.appendChild(slot);
      const card = slot.querySelector('article') as HTMLElement;
      card.getBoundingClientRect = () =>
        ({ left: 100, top: 40, width: 300, height: 60 }) as DOMRect;
      const setDragImage = vi.fn();
      const event = {
        clientX: 110,
        clientY: 50,
        currentTarget: slot,
        dataTransfer: { setData: vi.fn(), setDragImage },
      } as unknown as DragEvent;
      return { event, card, setDragImage };
    }

    it('usa como fantasma un clon de la tarjeta sola, tomado desde el punto donde se agarró', () => {
      const { event, card, setDragImage } = slotEvent();
      new CardDragReorder(['a']).onDragStart('a', event);

      expect(setDragImage).toHaveBeenCalledOnce();
      const [ghost, x, y] = setDragImage.mock.calls[0] as [HTMLElement, number, number];
      expect(ghost).not.toBe(card);
      expect(ghost.outerHTML).toContain('<h3>Texto</h3>');
      expect(ghost.querySelector('.drop-line')).toBeNull();
      expect(ghost.style.width).toBe('300px');
      expect([x, y]).toEqual([10, 10]);
      expect(ghost.querySelector('[id]')).toBeNull();
      expect(ghost.querySelector('[for]')).toBeNull();
    });

    it('retira el clon del documento en cuanto el navegador tomó la imagen', async () => {
      const { event } = slotEvent();
      new CardDragReorder(['a']).onDragStart('a', event);
      expect(document.querySelectorAll('[data-drag-ghost]')).toHaveLength(2);

      await new Promise((resolve) => setTimeout(resolve));

      expect(document.querySelectorAll('[data-drag-ghost]')).toHaveLength(1);
    });

    it('sin una tarjeta marcada deja la imagen que elige el navegador', () => {
      const setDragImage = vi.fn();
      const event = {
        currentTarget: document.createElement('div'),
        dataTransfer: { setData: vi.fn(), setDragImage },
      } as unknown as DragEvent;
      new CardDragReorder(['a']).onDragStart('a', event);
      expect(setDragImage).not.toHaveBeenCalled();
    });
  });

  it('el asa arma su slot en el acto, sin esperar a que se pinte, y lo desarma al soltar o al terminar', () => {
    const slot = document.createElement('div');
    slot.setAttribute('draggable', 'false');
    const grip = document.createElement('button');
    slot.appendChild(grip);
    const at = (target: HTMLElement) => ({ currentTarget: target }) as unknown as MouseEvent;
    const drag = new CardDragReorder(['a']);

    drag.armHandle('a', at(grip));
    expect(drag.armedId()).toBe('a');
    expect(slot.draggable).toBe(true);

    drag.disarm(at(grip));
    expect(drag.armedId()).toBeNull();
    expect(slot.draggable).toBe(false);

    drag.armHandle('a', at(grip));
    drag.onDragEnd(at(slot) as unknown as DragEvent);
    expect(slot.draggable).toBe(false);
  });

  it('se desarma aunque el ratón se suelte fuera del asa', () => {
    const slot = document.createElement('div');
    slot.setAttribute('draggable', 'false');
    const grip = document.createElement('button');
    slot.appendChild(grip);
    document.body.appendChild(slot);
    const drag = new CardDragReorder(['a']);

    drag.armHandle('a', { currentTarget: grip } as unknown as MouseEvent);
    document.body.dispatchEvent(new MouseEvent('mouseup', { bubbles: true }));

    expect(drag.armedId()).toBeNull();
    expect(slot.draggable).toBe(false);
    slot.remove();
  });

  it('mueve una tarjeta un lugar con el teclado, sin pasarse de los extremos', () => {
    const drag = new CardDragReorder(['a', 'b', 'c']);
    expect(drag.move('a', 1)).toBe(true);
    expect(drag.order()).toEqual(['b', 'a', 'c']);
    expect(drag.move('b', -1)).toBe(false);
    expect(drag.move('c', 1)).toBe(false);
    expect(drag.order()).toEqual(['b', 'a', 'c']);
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
