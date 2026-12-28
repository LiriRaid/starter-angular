import { TestBed } from '@angular/core/testing';
import { SaTable } from './sa-table';

describe('marcador de SaTable sobre las filas reales', () => {
  const columns = [{ field: 'name', header: 'Nombre' }];
  const create = async () => {
    const fixture = TestBed.createComponent(SaTable);
    fixture.componentRef.setInput('columns', columns);
    fixture.componentRef.setInput('dataKey', 'code');
    fixture.componentRef.setInput('skeletonPendingRows', [{ id: 'p1', name: 'Relleno' }, { id: 'p2', name: 'Relleno' }]);
    fixture.componentRef.setInput('loading', true);
    await fixture.whenStable();
    return fixture;
  };

  it('dibuja las filas anunciadas con sus propias celdas mientras carga, y después los datos', async () => {
    const fixture = await create();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('.sa-table-container')!.classList).toContain('sa-skr-loading');
    expect(element.querySelectorAll('tbody tr[data-sk-row]')).toHaveLength(2);
    expect(element.querySelectorAll('tbody [data-sk-dynamic]')).toHaveLength(2);
    expect(element.querySelector('tbody sa-skeleton')).toBeNull();

    fixture.componentRef.setInput('value', [{ code: 'a', name: 'Ana' }]);
    fixture.componentRef.setInput('loading', false);
    await fixture.whenStable();
    expect(element.querySelector('.sa-table-container')!.classList).not.toContain('sa-skr-loading');
    expect(element.querySelector('tbody')!.textContent).toContain('Ana');
    expect(element.querySelectorAll('tbody tr[data-sk-row]')).toHaveLength(1);
  });
});
