import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { SaPaginator } from './sa-paginator';

describe('SaPaginator', () => {
  let fixture: ComponentFixture<SaPaginator>;
  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const button = (label: string): HTMLButtonElement =>
    Array.from(element().querySelectorAll('button')).find(
      (candidate) => (candidate.getAttribute('aria-label') ?? candidate.textContent?.trim()) === label,
    ) as HTMLButtonElement;

  const render = async (page: number): Promise<number[]> => {
    fixture = TestBed.createComponent(SaPaginator);
    fixture.componentRef.setInput('page', page);
    fixture.componentRef.setInput('pageSize', 4);
    fixture.componentRef.setInput('total', 10);
    fixture.componentRef.setInput('itemLabel', 'productos');
    const asked: number[] = [];
    fixture.componentInstance.pageSelect.subscribe((next) => asked.push(next));
    await fixture.whenStable();
    return asked;
  };

  it('dice qué registros se muestran y pide otra página por su número', async () => {
    const asked = await render(1);
    expect(element().textContent).toContain('Mostrando 5 - 8 de 10 productos');
    for (const label of ['Primera pagina', 'Pagina anterior', 'Pagina siguiente', 'Ultima pagina', '3']) button(label).click();
    expect(asked).toEqual([1, 1, 3, 3, 3]);
    expect(button('2').getAttribute('aria-current')).toBe('page');
  });

  it('no pasa de la primera ni de la última página, y ofrece filas por página solo cuando hay elección', async () => {
    await render(2);
    expect(element().textContent).toContain('Mostrando 9 - 10 de 10 productos');
    expect(button('Pagina siguiente').disabled).toBe(true);
    expect(button('Ultima pagina').disabled).toBe(true);
    expect(element().querySelector('sa-select')).toBeNull();
    fixture.componentRef.setInput('pageSizeOptions', [4, 8]);
    await fixture.whenStable();
    expect(element().querySelector('sa-select')).not.toBeNull();
  });
});
