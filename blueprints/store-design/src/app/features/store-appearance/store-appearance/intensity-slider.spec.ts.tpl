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

  it('moves in steps of 1 % between the least that can be seen and 100 %', async () => {
    await render(75);
    expect(range().min).toBe('10');
    expect(range().max).toBe('100');
    expect(range().step).toBe('1');
    expect(range().value).toBe('75');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('75 %');
  });

  it('colours the bar only up to the thumb', async () => {
    await render(55);
    expect(range().style.getPropertyValue('--fill')).toBe('50%');
    fixture.componentRef.setInput('value', 100);
    await fixture.whenStable();
    expect(range().style.getPropertyValue('--fill')).toBe('100%');
    fixture.componentRef.setInput('value', 10);
    await fixture.whenStable();
    expect(range().style.getPropertyValue('--fill')).toBe('0%');
  });

  it('tells the new value as a number while the thumb is dragged', async () => {
    await render();
    const seen: number[] = [];
    fixture.componentInstance.valueChange.subscribe((value) => seen.push(value));
    for (const value of ['90', '47']) {
      range().value = value;
      range().dispatchEvent(new Event('input'));
    }
    expect(seen).toEqual([90, 47]);
  });

  it('has a name and says its value in words for a screen reader', async () => {
    await render(60);
    expect(range().getAttribute('aria-label')).toBe('Intensidad de fondo');
    expect(range().getAttribute('aria-valuetext')).toBe('60 %');
  });
});
