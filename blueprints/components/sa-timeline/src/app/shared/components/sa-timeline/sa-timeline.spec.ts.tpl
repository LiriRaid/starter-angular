import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, beforeEach } from 'vitest';
import { SaTimeline, type SaTimelineItem } from './sa-timeline';

const ITEMS: SaTimelineItem[] = [
  {
    label: '2018',
    title: 'El primer taller',
    body: 'Una mesa y dos herramientas.',
    imageUrl: '/taller.webp',
    imageAlt: 'El taller',
  },
  { label: '2021', title: 'La primera tienda' },
  { title: 'En línea', body: 'Ahora llegamos a todo el país.' },
];

describe('SaTimeline', () => {
  let fixture: ComponentFixture<SaTimeline>;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const entries = (): HTMLElement[] =>
    Array.from(element().querySelectorAll<HTMLElement>('li.sa-timeline-item'));

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [SaTimeline] }).compileComponents();
    fixture = TestBed.createComponent(SaTimeline);
    fixture.componentRef.setInput('items', ITEMS);
    await fixture.whenStable();
  });

  it('dibuja los hitos en orden, como una lista ordenada', () => {
    expect(element().querySelector('ol')).not.toBeNull();
    expect(
      entries().map((entry) => entry.querySelector('.sa-timeline-title')?.textContent?.trim()),
    ).toEqual(['El primer taller', 'La primera tienda', 'En línea']);
  });

  it('muestra solo las partes que tiene cada hito', () => {
    const [first, second, third] = entries();
    expect(first?.querySelector('.sa-timeline-label')?.textContent?.trim()).toBe('2018');
    expect(first?.querySelector('img')?.getAttribute('alt')).toBe('El taller');
    expect(second?.querySelector('.sa-timeline-body')).toBeNull();
    expect(second?.querySelector('img')).toBeNull();
    expect(third?.querySelector('.sa-timeline-label')).toBeNull();
  });

  it('va apilado por defecto y alterna sus lados cuando se pide', async () => {
    expect(element().querySelector('ol')?.classList.contains('sa-timeline-stacked')).toBe(true);
    fixture.componentRef.setInput('layout', 'alternating');
    await fixture.whenStable();
    const list = element().querySelector('ol') as HTMLElement;
    expect(list.classList.contains('sa-timeline-alternating')).toBe(true);
    expect(entries().map((entry) => entry.classList.contains('is-end'))).toEqual([
      false,
      true,
      false,
    ]);
  });

  it('da a la lista el nombre accesible que se le da', async () => {
    fixture.componentRef.setInput('ariaLabel', 'Nuestra historia');
    await fixture.whenStable();
    expect(element().querySelector('ol')?.getAttribute('aria-label')).toBe('Nuestra historia');
  });

  it('no dibuja nada más que la lista vacía cuando no hay hitos', async () => {
    fixture.componentRef.setInput('items', []);
    await fixture.whenStable();
    expect(entries()).toHaveLength(0);
  });
});
