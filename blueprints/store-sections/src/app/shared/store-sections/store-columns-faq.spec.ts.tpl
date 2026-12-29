import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { createSection, sanitizeStoreDesign, sectionType } from '@shared/store-design/store-design';
import { StoreFaqSection } from './store-faq-section';
import { StoreMulticolumnSection } from './store-multicolumn-section';

describe('las columnas de la tienda', () => {
  const columns = (icons: readonly string[]) => {
    const section = createSection('multicolumn', 'c');
    const blocks = (section.settings['blocks'] as Record<string, string>[]).map((block, index) => ({ ...block, icon: icons[index] ?? '' }));
    return { ...section, settings: { ...section.settings, blocks } };
  };

  it('dibuja el icono elegido en lugar de la imagen, y la imagen donde no hay ninguno', async () => {
    const fixture = TestBed.createComponent(StoreMulticolumnSection);
    fixture.componentRef.setInput('section', columns(['Truck']));
    await fixture.whenStable();
    const drawn = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.store-column'));
    expect(drawn[0]!.querySelector('.store-column-icon sa-icon')).not.toBeNull();
    expect(drawn[0]!.querySelector('img')).toBeNull();
    expect(drawn[1]!.querySelector('.store-column-icon')).toBeNull();
    expect(drawn[1]!.querySelector('img')).not.toBeNull();
  });

  it('conserva solo iconos de la lista', () => {
    const [clean] = sanitizeStoreDesign({ sections: [columns(['Truck', 'Nope'])] }).sections;
    expect((clean!.settings['blocks'] as Record<string, string>[]).map((block) => block['icon'])).toEqual(['Truck', '', '']);
    const field = sectionType('multicolumn')!.fields.find((entry) => entry.key === 'blocks');
    expect(field?.kind === 'items' && field.fields.find((entry) => entry.key === 'icon')?.kind).toBe('select');
  });
});

describe('las preguntas frecuentes de la tienda', () => {
  let fixture: ComponentFixture<StoreFaqSection>;
  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const buttons = (): HTMLButtonElement[] => Array.from(element().querySelectorAll<HTMLButtonElement>('.store-question button'));
  const panels = (): HTMLElement[] => Array.from(element().querySelectorAll<HTMLElement>('.store-question .sa-collapse-grid'));

  it('abre y cierra cada respuesta con el acordeón, cada una independiente de las demás', async () => {
    fixture = TestBed.createComponent(StoreFaqSection);
    fixture.componentRef.setInput('section', createSection('faq', 'f'));
    await fixture.whenStable();
    expect(buttons().map((button) => button.getAttribute('aria-expanded'))).toEqual(['false', 'false', 'false']);
    expect(panels()[0]!.classList).toContain('is-collapsed');
    expect(panels()[0]!.hasAttribute('inert')).toBe(true);
    expect(buttons()[0]!.getAttribute('aria-controls')).toBe(panels()[0]!.id);

    buttons()[0]!.click();
    buttons()[1]!.click();
    await fixture.whenStable();
    expect(buttons().map((button) => button.getAttribute('aria-expanded'))).toEqual(['true', 'true', 'false']);
    expect(panels()[0]!.classList).not.toContain('is-collapsed');
    expect(panels()[0]!.hasAttribute('inert')).toBe(false);

    buttons()[0]!.click();
    await fixture.whenStable();
    expect(panels()[0]!.classList).toContain('is-collapsed');
  });
});
