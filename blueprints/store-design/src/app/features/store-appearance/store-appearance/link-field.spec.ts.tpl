import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { By } from '@angular/platform-browser';

import { SaInput, SaSelect } from '@shared/components';
import { LinkField } from './link-field';

describe('LinkField', () => {
  let fixture: ComponentFixture<LinkField>;
  let written: string[];
  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const select = (): SaSelect => fixture.debugElement.query(By.directive(SaSelect)).componentInstance as SaSelect;
  const labels = (): string[] => (select().options() as { label: string }[]).map((option) => option.label);
  const text = (): HTMLInputElement | null => element().querySelector('sa-input input');

  const render = async (value = ''): Promise<void> => {
    fixture = TestBed.createComponent(LinkField);
    fixture.componentRef.setInput('inputId', 'enlace');
    fixture.componentRef.setInput('label', 'Enlace del botón');
    fixture.componentRef.setInput('value', value);
    written = [];
    fixture.componentInstance.valueChange.subscribe((next) => written.push(next));
    await fixture.whenStable();
  };

  it('offers the pages of the store with their real route and, apart, no link and another address', async () => {
    await render();
    expect(labels()).toEqual(['Sin enlace', 'Inicio', 'Novedades', 'Tienda', 'Nosotros', 'Otra dirección']);
    const routes = (select().options() as { value: string }[]).map((option) => option.value);
    expect(routes).toContain('/store');
    expect(routes).toContain('/new-arrivals');
  });

  it('writes the route of the page that is chosen', async () => {
    await render();
    select().onChange('/store');
    expect(written).toEqual(['/store']);
    select().onChange('/about');
    expect(written).toEqual(['/store', '/about']);
  });

  it('writes an empty link for «Sin enlace»', async () => {
    await render('/store');
    select().onChange('__none');
    expect(written).toEqual(['']);
  });

  it('shows the page of a route of the store and no address field', async () => {
    await render('/store');
    expect(text()).toBeNull();
    expect(element().textContent).toContain('Tienda');
  });

  it('shows the address field when the link is not a page, with what was written', async () => {
    await render('https://ejemplo.com/ofertas');
    expect(text()?.value).toBe('https://ejemplo.com/ofertas');
    expect(element().textContent).toContain('Otra dirección');
  });

  it('opens the address field empty when «Otra dirección» is chosen over a page, and writes what is typed', async () => {
    await render('/store');
    select().onChange('__other');
    await fixture.whenStable();
    expect(written).toEqual(['']);
    expect(text()).not.toBeNull();
    const input = fixture.debugElement.query(By.directive(SaInput)).componentInstance as SaInput;
    input.valueChange.emit('https://ejemplo.com');
    expect(written).toEqual(['', 'https://ejemplo.com']);
  });

  it('closes the address field when the link becomes a page from outside, for example when undoing', async () => {
    await render('/store');
    select().onChange('__other');
    fixture.componentRef.setInput('value', 'https://ejemplo.com');
    await fixture.whenStable();
    expect(text()).not.toBeNull();
    fixture.componentRef.setInput('value', '/about');
    await fixture.whenStable();
    expect(text()).toBeNull();
    expect(element().textContent).toContain('Nosotros');
  });
});
