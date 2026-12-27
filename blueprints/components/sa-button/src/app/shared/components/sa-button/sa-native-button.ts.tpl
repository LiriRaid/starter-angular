import { Directive, ElementRef, inject } from '@angular/core';

/**
 * `<button sa-button>`: un botón con diseño propio (chips, miniaturas, acordeones, asas de arrastre, enlaces de texto).
 * Sigue siendo el mismo `<button>`, con sus clases, atributos y eventos; aquí va lo que todos deben cumplir. Para un
 * botón de acción usa `<sa-button>`.
 */
// El atributo se llama como el componente (`sa-button`), no en camelCase.
// eslint-disable-next-line @angular-eslint/directive-selector
@Directive({ selector: 'button[sa-button]' })
export class SaNativeButton {
  constructor() {
    // Sin `type`, un botón dentro de un formulario lo envía.
    const element = inject<ElementRef<HTMLButtonElement>>(ElementRef).nativeElement;
    if (!element.hasAttribute('type')) element.setAttribute('type', 'button');
  }
}
