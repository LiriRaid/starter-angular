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

  it('creates the component', () => {
    expect(component).toBeTruthy();
  });

  // El paginador mide lo mismo cargando que cargado: la pantalla no crece al llegar la lista.
  it('keeps the place of the paginator while the list loads in place, and none for an empty list', () => {
    ref.setInput('value', []);
    ref.setInput('loading', true);
    ref.setInput('skeletonPendingRows', ITEMS);
    fixture.detectChanges();
    expect([component.showPaginator(), component.totalRecords()]).toEqual([true, 25]);
    ref.setInput('skeletonPendingRows', []);
    fixture.detectChanges();
    expect(component.showPaginator()).toBe(false);
  });

  it('first page shows first 10 items', () => {
    expect(component.displayValue().length).toBe(10);
    expect((component.displayValue()[0] as TestRow).id).toBe(1);
  });

  it('nextPage advances to the second page', () => {
    component.nextPage();
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(11);
  });

  it('lastPage navigates to the last page', () => {
    component.lastPage();
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(21);
  });

  it('firstPage returns to page 1 from last', () => {
    component.lastPage();
    component.firstPage();
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(1);
  });

  it('totalPages is calculated from totalRecords and rows', () => {
    expect(component.totalPages()).toBe(3);
  });

  it('offers the number of rows it starts with, so the selector never shows empty', () => {
    expect(component.pageOptions()).toEqual([10, 25, 50]);
    ref.setInput('rows', 20);
    fixture.detectChanges();
    expect(component.pageOptions()).toEqual([10, 20, 25, 50]);
  });

  it('resolveField returns the correct field value from a row', () => {
    const row = { id: 42, name: 'Test' };
    expect(component.resolveField(row, 'name')).toBe('Test');
  });

  it('skeletonItems returns an array of the skeletonRows length', () => {
    ref.setInput('skeletonRows', 6);
    fixture.detectChanges();
    expect(component.skeletonItems().length).toBe(6);
  });

  it('displayValue returns skeleton items when loading', () => {
    ref.setInput('loading', true);
    ref.setInput('skeletonRows', 4);
    fixture.detectChanges();
    expect(component.displayValue().length).toBe(4);
  });

  it('toggleExpand expands then collapses a row', () => {
    const row = ITEMS[0];
    expect(component.isExpanded(row)).toBe(false);
    component.toggleExpand(row);
    expect(component.isExpanded(row)).toBe(true);
    component.toggleExpand(row);
    expect(component.isExpanded(row)).toBe(false);
  });

  it('exposes an accessible label for the row expansion control', () => {
    expect(component.expandButtonLabel()).toBe('Mostrar detalles de la fila');
    ref.setInput('expandButtonLabel', 'Mostrar permisos del rol');
    fixture.detectChanges();
    expect(component.expandButtonLabel()).toBe('Mostrar permisos del rol');
  });

  it('headerClass contains the alignment class for right-aligned column', () => {
    const cls = component.headerClass({ field: 'id', header: 'ID', align: 'right' });
    expect(cls).toContain('text-right');
  });

  it('cellClass contains the alignment class for center-aligned column', () => {
    const cls = component.cellClass({ field: 'id', header: 'ID', align: 'center' });
    expect(cls).toContain('text-center');
  });

  it('goToPage navigates to the correct page', () => {
    component.goToPage(2);
    fixture.detectChanges();
    expect((component.displayValue()[0] as TestRow).id).toBe(11);
  });

  it('onRowClick does not emit when loading', () => {
    const spy = vi.spyOn(component.rowClick, 'emit');
    ref.setInput('loading', true);
    ref.setInput('clickableRows', true);
    fixture.detectChanges();
    component.onRowClick(ITEMS[0], new MouseEvent('click'));
    expect(spy).not.toHaveBeenCalled();
  });
});

describe('SaTable paginator while loading', () => {
  it('stays as it is, with no skeleton bar over it, and cannot be pressed', async () => {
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

describe('SaTable chevron and checkbox while loading in place', () => {
  it('are bars of the same skeleton, not another skeleton on top', async () => {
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

describe('SaTable range while a server-side list loads', () => {
  it('counts the rows on their way, not the ones it has not got yet', async () => {
    const fixture = TestBed.createComponent(SaTable<{ id: number }>);
    fixture.componentRef.setInput('lazy', true);
    fixture.componentRef.setInput('lazyTotalRecords', 0);
    fixture.componentRef.setInput('loading', true);
    fixture.componentRef.setInput('skeletonPendingRows', [{ id: 1 }, { id: 2 }]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('sa-paginator')!.textContent).toContain('1 - 2 de 2');
  });
});

describe('SaTable closed rows', () => {
  it('keep their detail out of reach of the keyboard until they are opened', async () => {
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
