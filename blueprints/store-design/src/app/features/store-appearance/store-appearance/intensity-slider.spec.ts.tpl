import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { IntensitySlider } from './intensity-slider';

describe('IntensitySlider', () => {
  let fixture: ComponentFixture<IntensitySlider>;
  const range = (): HTMLInputElement => (fixture.nativeElement as HTMLElement).querySelector('input[type="range"]')!;

  const render = async (value = 100): Promise<void> => {
    fixture = TestBed.createComponent(IntensitySlider);
    fixture.componentRef.setInput('label', 'Intensidad de fondo');
    fixture.componentRef.setInput('value', value);
    await fixture.whenStable();
  };

  it('avanza en pasos de 1 % entre lo mínimo que se ve y el 100 %', async () => {
    await render(75);
    expect(range().min).toBe('10');
    expect(range().max).toBe('100');
    expect(range().step).toBe('1');
    expect(range().value).toBe('75');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('75 %');
  });

  it('colorea la barra solo hasta el tirador', async () => {
    await render(55);
    expect(range().style.getPropertyValue('--fill')).toBe('50%');
    fixture.componentRef.setInput('value', 100);
    await fixture.whenStable();
    expect(range().style.getPropertyValue('--fill')).toBe('100%');
    fixture.componentRef.setInput('value', 10);
    await fixture.whenStable();
    expect(range().style.getPropertyValue('--fill')).toBe('0%');
  });

  it('dice el valor nuevo como número mientras se arrastra el tirador', async () => {
    await render();
    const seen: number[] = [];
    fixture.componentInstance.valueChange.subscribe((value) => seen.push(value));
    for (const value of ['90', '47']) {
      range().value = value;
      range().dispatchEvent(new Event('input'));
    }
    expect(seen).toEqual([90, 47]);
  });

  it('tiene un nombre y dice su valor en palabras a un lector de pantalla', async () => {
    await render(60);
    expect(range().getAttribute('aria-label')).toBe('Intensidad de fondo');
    expect(range().getAttribute('aria-valuetext')).toBe('60 %');
  });
});
