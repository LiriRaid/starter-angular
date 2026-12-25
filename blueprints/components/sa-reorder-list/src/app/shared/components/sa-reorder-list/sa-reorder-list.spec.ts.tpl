import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, beforeEach, vi } from 'vitest';
import { Component, ComponentRef, TemplateRef, signal } from '@angular/core';
import type { CdkDragDrop } from '@angular/cdk/drag-drop';
import { SaReorderList } from './sa-reorder-list';

describe('SaReorderList', () => {
  let fixture: ComponentFixture<SaReorderList<string>>;
  let component: SaReorderList<string>;
  let ref: ComponentRef<SaReorderList<string>>;

  function dragEvent(previousIndex: number, currentIndex: number): CdkDragDrop<string[]> {
    return { previousIndex, currentIndex } as CdkDragDrop<string[]>;
  }

  beforeEach(async () => {
    TestBed.overrideComponent(SaReorderList, {
      set: { template: '' },
    });

    await TestBed.configureTestingModule({
      imports: [SaReorderList],
    }).compileComponents();

    fixture = TestBed.createComponent(SaReorderList<string>);
    component = fixture.componentInstance;
    ref = fixture.componentRef;
    ref.setInput('items', ['a', 'b', 'c']);
    ref.setInput('itemTemplate', {} as TemplateRef<unknown>);
    ref.setInput('trackBy', (item: string) => item);
    fixture.detectChanges();
  });

  it('creates the component', () => {
    expect(component).toBeTruthy();
  });

  it('reordena hacia adelante y emite el array resultante', () => {
    const emitSpy = vi.spyOn(component.reordered, 'emit');

    component.onDrop(dragEvent(0, 2));

    expect(emitSpy).toHaveBeenCalledWith(['b', 'c', 'a']);
  });

  it('reordena hacia atras y emite el array resultante', () => {
    const emitSpy = vi.spyOn(component.reordered, 'emit');

    component.onDrop(dragEvent(2, 0));

    expect(emitSpy).toHaveBeenCalledWith(['c', 'a', 'b']);
  });

  it('no emite cuando previousIndex y currentIndex son iguales', () => {
    const emitSpy = vi.spyOn(component.reordered, 'emit');

    component.onDrop(dragEvent(1, 1));

    expect(emitSpy).not.toHaveBeenCalled();
  });

  it('no muta el array original al reordenar', () => {
    const original = component.items();

    component.onDrop(dragEvent(0, 1));

    expect(component.items()).toBe(original);
    expect(original).toEqual(['a', 'b', 'c']);
  });

  it('usa la clave estable provista por el consumidor', () => {
    ref.setInput('trackBy', (item: string) => `field-${item}`);
    fixture.detectChanges();

    expect(component.trackItem('b')).toBe('field-b');
  });
});

/** Un consumidor con su plantilla de fila, como se usa de verdad. */
@Component({
  imports: [SaReorderList],
  template: `
    <ng-template #row let-item
      ><div class="row">{{ item }}</div></ng-template
    >
    <sa-reorder-list
      [items]="items()"
      [itemTemplate]="row"
      [trackBy]="byText"
      [handle]="handle()"
      (reordered)="items.set($event)"
    />
  `,
})
class ReorderHost {
  readonly items = signal(['a', 'b', 'c']);
  readonly handle = signal(false);
  readonly byText = (item: string): string => item;
}

describe('SaReorderList con asa', () => {
  let fixture: ComponentFixture<ReorderHost>;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const handles = (): HTMLButtonElement[] =>
    Array.from(element().querySelectorAll<HTMLButtonElement>('.sa-reorder-handle'));
  const press = async (index: number, key: string): Promise<KeyboardEvent> => {
    const event = new KeyboardEvent('keydown', { key, bubbles: true, cancelable: true });
    handles()[index]?.dispatchEvent(event);
    await fixture.whenStable();
    await new Promise((resolve) => setTimeout(resolve));
    return event;
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [ReorderHost] }).compileComponents();
    fixture = TestBed.createComponent(ReorderHost);
    await fixture.whenStable();
  });

  it('no dibuja el asa si no se pide, y con `handle` cada fila lleva la suya con nombre', async () => {
    expect(handles()).toHaveLength(0);
    fixture.componentInstance.handle.set(true);
    await fixture.whenStable();
    expect(handles().map((handle) => handle.getAttribute('aria-label'))).toEqual(
      [1, 2, 3].map((place) => `Reordenar elemento ${place} (flechas arriba y abajo)`),
    );
  });

  it('mueve la fila un lugar con las flechas y el foco la sigue, sin pasarse de los extremos', async () => {
    fixture.componentInstance.handle.set(true);
    await fixture.whenStable();
    const event = await press(0, 'ArrowDown');
    expect(event.defaultPrevented).toBe(true);
    expect(fixture.componentInstance.items()).toEqual(['b', 'a', 'c']);
    await press(2, 'ArrowDown');
    await press(0, 'ArrowUp');
    expect(fixture.componentInstance.items()).toEqual(['b', 'a', 'c']);
    expect((await press(1, 'Tab')).defaultPrevented).toBe(false);
  });
});
