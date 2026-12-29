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

  it('ofrece las páginas de la tienda con su ruta real y, aparte, sin enlace y otra dirección', async () => {
    await render();
    expect(labels()).toEqual(['Sin enlace', 'Inicio', 'Novedades', 'Tienda', 'Nosotros', 'Otra dirección']);
    const routes = (select().options() as { value: string }[]).map((option) => option.value);
    expect(routes).toContain('/store');
    expect(routes).toContain('/new-arrivals');
  });

  it('escribe la ruta de la página que se elige', async () => {
    await render();
    select().onChange('/store');
    expect(written).toEqual(['/store']);
    select().onChange('/about');
    expect(written).toEqual(['/store', '/about']);
  });

  it('escribe un enlace vacío con «Sin enlace»', async () => {
    await render('/store');
    select().onChange('__none');
    expect(written).toEqual(['']);
  });

  it('muestra la página de una ruta de la tienda y ningún campo de dirección', async () => {
    await render('/store');
    expect(text()).toBeNull();
    expect(element().textContent).toContain('Tienda');
  });

  it('muestra el campo de dirección cuando el enlace no es una página, con lo escrito', async () => {
    await render('https://ejemplo.com/ofertas');
    expect(text()?.value).toBe('https://ejemplo.com/ofertas');
    expect(element().textContent).toContain('Otra dirección');
  });

  it('abre vacío el campo de dirección al elegir «Otra dirección» sobre una página, y escribe lo tecleado', async () => {
    await render('/store');
    select().onChange('__other');
    await fixture.whenStable();
    expect(written).toEqual(['']);
    expect(text()).not.toBeNull();
    const input = fixture.debugElement.query(By.directive(SaInput)).componentInstance as SaInput;
    input.valueChange.emit('https://ejemplo.com');
    expect(written).toEqual(['', 'https://ejemplo.com']);
  });

  it('cierra el campo de dirección cuando el enlace pasa a ser una página desde fuera, por ejemplo al deshacer', async () => {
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
