import { framingPosition, framingKeyMovement, framingDragMovement } from './image-framing';

describe('encuadre de imagen', () => {
  it('da formato al punto elegido', () => {
    expect(framingPosition({ x: 20, y: 80 })).toBe('20% 80%');
  });
  it('mueve un punto con el teclado', () => {
    expect(framingKeyMovement({ x: 50, y: 50 }, 'ArrowDown')).toEqual({ x: 50, y: 51 });
    expect(framingKeyMovement({ x: 50, y: 50 }, 'Tab')).toBeNull();
  });
  it('se mueve solo en los ejes con desbordamiento recortado', () => {
    expect(framingDragMovement({ x: 50, y: 50 }, 20, 20, 0, 100)).toEqual({ x: 50, y: 30 });
  });
});
