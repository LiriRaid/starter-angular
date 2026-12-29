import { TestBed } from '@angular/core/testing';

import { SaThreadFind, matchRanges, shownText } from './sa-thread-find';

describe('SaThreadFind', () => {
  it('marca las letras encontradas dentro de cada mensaje, sean cuales sean sus acentos o mayúsculas', () => {
    const list = document.createElement('ol');
    list.innerHTML = '<li data-message="1"><p>No fuiste tú, FUÍSTE yo</p></li><li><p>fuiste fuera</p></li>';
    expect(matchRanges(list, 'fuiste').map((range) => range.toString())).toEqual(['fuiste', 'FUÍSTE']);
    expect(matchRanges(list, '  ')).toEqual([]);
  });

  it('marca también lo que está dentro del marco de un correo diseñado', () => {
    const list = document.createElement('ol');
    list.innerHTML = '<li data-message="1"><iframe></iframe></li>';
    document.body.append(list);
    const inside = list.querySelector('iframe')!.contentDocument!;
    inside.body.innerHTML = '<p>La transferencia ya salió</p>';
    expect(matchRanges(list, 'transferencia').map((range) => [range.toString(), range.startContainer.ownerDocument === inside])).toEqual([['transferencia', true]]);
    list.remove();
  });

  it('ocupa toda la cabecera, hasta las flechas', async () => {
    const fixture = TestBed.createComponent(SaThreadFind);
    fixture.componentRef.setInput('messages', []);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('sa-search')!.classList).toContain('w-full');
  });

  it('pide el foco al abrirse, salvo donde solo se muestra', async () => {
    const focused = async (focusOnOpen: boolean) => {
      const fixture = TestBed.createComponent(SaThreadFind);
      fixture.componentRef.setInput('messages', []);
      fixture.componentRef.setInput('focusOnOpen', focusOnOpen);
      document.body.append(fixture.nativeElement);
      await fixture.whenStable();
      const inside = (fixture.nativeElement as HTMLElement).contains(document.activeElement);
      fixture.destroy();
      return inside;
    };
    expect(await focused(true)).toBe(true);
    expect(await focused(false)).toBe(false);
  });

  it('busca sin acentos ni etiquetas, empieza por la última y recorre las coincidencias', async () => {
    const fixture = TestBed.createComponent(SaThreadFind);
    fixture.componentRef.setInput('messages', [
      { id: 1, text: '¿Hay blusá en talla M?' },
      { id: 2, text: shownText('<p>Sí, la <strong>blu</strong>sa mostaza</p>') },
      { id: 3, text: 'Gracias' },
    ]);
    const found: (number | null)[] = [];
    fixture.componentInstance.found.subscribe((id) => found.push(id));
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const input = element.querySelector('input')!;
    input.value = 'BLUSA';
    input.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    expect(found.at(-1)).toBe(2);
    expect(element.querySelector('[role="status"]')!.textContent).toContain('2 de 2');
    element.querySelector<HTMLButtonElement>('button[aria-label="Coincidencia anterior"]')!.click();
    await fixture.whenStable();
    expect(found.at(-1)).toBe(1);
    input.value = 'nada de esto';
    input.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    expect(found.at(-1)).toBeNull();
    expect(element.querySelector('[role="status"]')!.textContent).toContain('Sin resultados');
  });
});
