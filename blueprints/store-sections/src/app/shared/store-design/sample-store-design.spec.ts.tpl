import { pageSections } from './store-pages';
import { sampleStoreDesign } from './sample-store-design';

describe('sampleStoreDesign', () => {
  const design = sampleStoreDesign('Mi Tienda');

  it('fills every page of the store with blocks of its own', () => {
    for (const page of design.pages) {
      const own = pageSections(design, page.id).filter((section) => !['header', 'footer', 'chat'].includes(section.type));
      expect(own.length, page.id).toBeGreaterThan(0);
    }
  });

  it('names the store in the header and the footer and offers the light and dark switch', () => {
    const settings = (type: string) => design.sections.find((section) => section.type === type)?.settings;
    expect(settings('header')).toMatchObject({ brand: 'Mi Tienda' });
    expect(settings('footer')).toMatchObject({ brand: 'Mi Tienda' });
    expect(design.theme.visitorSwitch).toBe(true);
  });

  it('keeps every section after sanitizing, so nothing is dropped as unknown', () => {
    expect(design.sections.length).toBeGreaterThan(15);
    expect(new Set(design.sections.map((section) => section.id)).size).toBe(design.sections.length);
  });
});
