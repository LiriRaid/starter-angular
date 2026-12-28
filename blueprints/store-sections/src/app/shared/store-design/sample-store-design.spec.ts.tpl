import { pageSections } from './store-pages';
import { sampleStoreDesign } from './sample-store-design';

describe('sampleStoreDesign', () => {
  const design = sampleStoreDesign('Mi Tienda');

  it('llena cada página de la tienda con bloques propios', () => {
    for (const page of design.pages) {
      const own = pageSections(design, page.id).filter((section) => !['header', 'footer', 'chat'].includes(section.type));
      expect(own.length, page.id).toBeGreaterThan(0);
    }
  });

  it('nombra la tienda en la cabecera y el pie y ofrece el cambio claro y oscuro', () => {
    const settings = (type: string) => design.sections.find((section) => section.type === type)?.settings;
    expect(settings('header')).toMatchObject({ brand: 'Mi Tienda' });
    expect(settings('footer')).toMatchObject({ brand: 'Mi Tienda' });
    expect(design.theme.visitorSwitch).toBe(true);
  });

  it('conserva todas las secciones tras depurar, así nada se descarta como desconocido', () => {
    expect(design.sections.length).toBeGreaterThan(15);
    expect(new Set(design.sections.map((section) => section.id)).size).toBe(design.sections.length);
  });
});
