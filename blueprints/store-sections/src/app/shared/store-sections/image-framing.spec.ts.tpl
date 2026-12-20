import { framingPosition, framingKeyMovement, framingDragMovement } from './image-framing';

describe('image framing', () => {
  it('formats the selected point', () => {
    expect(framingPosition({ x: 20, y: 80 })).toBe('20% 80%');
  });
  it('moves a point with the keyboard', () => {
    expect(framingKeyMovement({ x: 50, y: 50 }, 'ArrowDown')).toEqual({ x: 50, y: 51 });
    expect(framingKeyMovement({ x: 50, y: 50 }, 'Tab')).toBeNull();
  });
  it('moves only on axes with cropped overflow', () => {
    expect(framingDragMovement({ x: 50, y: 50 }, 20, 20, 0, 100)).toEqual({ x: 50, y: 30 });
  });
});
