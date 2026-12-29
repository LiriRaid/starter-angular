import { TestBed } from '@angular/core/testing';
import { SaDonut, halfPose } from './sa-donut';

describe('SaDonut', () => {
  it('gira cada mitad hasta donde llega su tramo del anillo', () => {
    expect(halfPose('right', 90)).toEqual({ transform: 'rotate(-90deg)', opacity: 1 });
    expect(halfPose('left', 90)).toEqual({ transform: 'rotate(-180deg)', opacity: 0 });
    expect(halfPose('left', 270)).toEqual({ transform: 'rotate(-90deg)', opacity: 1 });
  });

  it('dibuja un arco por cada segmento', async () => {
    const fixture = TestBed.createComponent(SaDonut);
    fixture.componentRef.setInput('segments', [{ value: 1, color: 'red' }, { value: 3, color: 'blue' }]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('.donut-arc')).toHaveLength(2);
  });
});
