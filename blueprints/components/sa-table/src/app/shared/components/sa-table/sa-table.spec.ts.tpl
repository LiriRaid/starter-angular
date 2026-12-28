import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { ComponentRef } from '@angular/core';
import { SaTable } from './sa-table';

type TestRow = { id: number; name: string };

describe('SaTable', () => {
  let fixture: ComponentFixture<SaTable<TestRow>>;
  let component: SaTable<TestRow>;
  let ref: ComponentRef<SaTable<TestRow>>;

  const ITEMS = Array.from({ length: 25 }, (_, i) => ({ id: i + 1, name: `Item ${i + 1}` }));

  beforeEach(async () => {
    TestBed.overrideComponent(SaTable, { set: { imports: [], template: '' } });

    await TestBed.configureTestingModule({
      imports: [SaTable],
    }).compileComponents();

    fixture = TestBed.createComponent<SaTable<TestRow>>(SaTable);
    component = fixture.componentInstance;
    ref = fixture.componentRef;
    ref.setInput('value', ITEMS);
    ref.setInput('rows', 10);
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  // El paginador mide lo mismo cargando que cargado: la pantalla no crece al llegar la lista.
  it('guarda el sitio del paginador mientras la lista carga en el mismo lugar, y ninguno con la lista vacía', () => {
    ref.setInput('value', []);
    ref.setInput('loading', true);
    ref.setInput('skeletonPendingRows', ITEMS);
    fixture.detectChanges();
    expect([component.showPaginator(), component.totalRecords()]).toEqual([true, 25]);
    ref.setInput('skeletonPendingRows', []);
    fixture.detectChanges();
    expect(component.showPaginator()).toBe(false);
  });

  it('la primera página muestra los primeros 10 elementos', () => {
    expect(component.displayValue().length).toBe(10);
    expect((component.displayValue()[0] as TestRow).id).toBe(1);
  });

  it('nextPage avanza a la segunda página', () => {
    component.nextPage();
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(11);
  });

  it('lastPage va a la última página', () => {
    component.lastPage();
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(21);
  });

  it('firstPage vuelve a la página 1 desde la última', () => {
    component.lastPage();
    component.firstPage();
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(1);
  });

  it('totalPages se calcula a partir de totalRecords y rows', () => {
    expect(component.totalPages()).toBe(3);
  });

  it('ofrece el número de filas con el que arranca, para que el selector nunca se vea vacío', () => {
    expect(component.pageOptions()).toEqual([10, 25, 50]);
    ref.setInput('rows', 20);
    fixture.detectChanges();
    expect(component.pageOptions()).toEqual([10, 20, 25, 50]);
  });

  it('resolveField devuelve el valor correcto del campo de una fila', () => {
    const row = { id: 42, name: 'Test' };
    expect(component.resolveField(row, 'name')).toBe('Test');
  });

  it('skeletonItems devuelve una lista del largo de skeletonRows', () => {
    ref.setInput('skeletonRows', 6);
    fixture.detectChanges();
    expect(component.skeletonItems().length).toBe(6);
  });

  it('displayValue devuelve elementos de relleno cuando carga', () => {
    ref.setInput('loading', true);
    ref.setInput('skeletonRows', 4);
    fixture.detectChanges();
    expect(component.displayValue().length).toBe(4);
  });

  it('toggleExpand expande y luego contrae una fila', () => {
    const row = ITEMS[0];
    expect(component.isExpanded(row)).toBe(false);
    component.toggleExpand(row);
    expect(component.isExpanded(row)).toBe(true);
    component.toggleExpand(row);
    expect(component.isExpanded(row)).toBe(false);
  });

  it('expone una etiqueta accesible para el control de expandir la fila', () => {
    expect(component.expandButtonLabel()).toBe('Mostrar detalles de la fila');
    ref.setInput('expandButtonLabel', 'Mostrar permisos del rol');
    fixture.detectChanges();
    expect(component.expandButtonLabel()).toBe('Mostrar permisos del rol');
  });

  it('headerClass contiene la clase de alineación en una columna a la derecha', () => {
    const cls = component.headerClass({ field: 'id', header: 'ID', align: 'right' });
    expect(cls).toContain('text-right');
  });

  it('cellClass contiene la clase de alineación en una columna centrada', () => {
    const cls = component.cellClass({ field: 'id', header: 'ID', align: 'center' });
    expect(cls).toContain('text-center');
  });

  it('goToPage va a la página correcta', () => {
    component.goToPage(2);
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(11);
  });

  it('onRowClick no emite mientras carga', () => {
    const spy = vi.spyOn(component.rowClick, 'emit');
    ref.setInput('loading', true);
    ref.setInput('clickableRows', true);
    fixture.detectChanges();
    component.onRowClick(ITEMS[0], new MouseEvent('click'));
    expect(spy).not.toHaveBeenCalled();
  });
});

describe('paginador de SaTable mientras carga', () => {
  it('se queda como está, sin barra de relleno encima, y no se puede pulsar', async () => {
    const fixture = TestBed.createComponent(SaTable<{ id: number }>);
    fixture.componentRef.setInput('loading', true);
    fixture.componentRef.setInput('skeletonPendingRows', Array.from({ length: 25 }, (_, id) => ({ id })));
    await fixture.whenStable();
    const paginator = (fixture.nativeElement as HTMLElement).querySelector('sa-paginator')!;
    expect(paginator).not.toBeNull();
    expect(paginator.closest('[data-sk-dynamic]')).toBeNull();
    expect(paginator.closest('[inert]')).not.toBeNull();
  });
});

describe('flecha y casilla de SaTable mientras carga en el mismo lugar', () => {
  it('son barras del mismo marcador de carga, no otro encima', async () => {
    const fixture = TestBed.createComponent(SaTable<{ id: number }>);
    fixture.componentRef.setInput('loading', true);
    fixture.componentRef.setInput('expandable', true);
    fixture.componentRef.setInput('selectable', true);
    fixture.componentRef.setInput('columns', [{ field: 'id', header: 'Id' }]);
    fixture.componentRef.setInput('skeletonPendingRows', [{ id: 1 }]);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('tbody sa-skeleton')).toBeNull();
    expect(element.querySelector('tbody .sa-table-chevron[data-sk-dynamic]')).not.toBeNull();
    expect(element.querySelector('tbody .sa-table-checkbox-td [data-sk-dynamic] sa-checkbox')).not.toBeNull();
  });
});

describe('rango de SaTable mientras carga una lista del servidor', () => {
  it('cuenta las filas en camino, no las que aún no tiene', async () => {
    const fixture = TestBed.createComponent(SaTable<{ id: number }>);
    fixture.componentRef.setInput('lazy', true);
    fixture.componentRef.setInput('lazyTotalRecords', 0);
    fixture.componentRef.setInput('loading', true);
    fixture.componentRef.setInput('skeletonPendingRows', [{ id: 1 }, { id: 2 }]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('sa-paginator')!.textContent).toContain('1 - 2 de 2');
  });
});

describe('filas cerradas de SaTable', () => {
  it('dejan su detalle fuera del alcance del teclado hasta que se abren', async () => {
    const fixture = TestBed.createComponent(SaTable<{ id: number }>);
    fixture.componentRef.setInput('expandable', true);
    fixture.componentRef.setInput('columns', [{ field: 'id', header: 'Id' }]);
    const row = { id: 1 };
    fixture.componentRef.setInput('value', [row]);
    await fixture.whenStable();
    const clip = () => (fixture.nativeElement as HTMLElement).querySelector('.sa-table-expansion-clip')!;
    expect(clip().hasAttribute('inert')).toBe(true);
    fixture.componentInstance.toggleExpand(row);
    await fixture.whenStable();
    expect(clip().hasAttribute('inert')).toBe(false);
  });
});
