import { TestBed } from '@angular/core/testing';

import { createSection } from '@core/store-design/store-design';
import { STORE_DOCUMENT_SOURCE } from '@core/storefront/store-document';
import { StorefrontService } from '@core/storefront/storefront.service';
import { Home } from './home';

const render = async (stored: unknown): Promise<HTMLElement> => {
  TestBed.configureTestingModule({
    imports: [Home],
    providers: [
      { provide: STORE_DOCUMENT_SOURCE, useValue: { load: () => Promise.resolve(stored) } },
    ],
  });
  await TestBed.inject(StorefrontService).load();
  const fixture = TestBed.createComponent(Home);
  await fixture.whenStable();
  return fixture.nativeElement as HTMLElement;
};

const drawn = (element: HTMLElement): (string | undefined)[] =>
  Array.from(element.querySelectorAll<HTMLElement>('[data-store-section]')).map(
    (node) => node.dataset['storeSection'],
  );

describe('Home', () => {
  afterEach(() => document.documentElement.classList.remove('dark'));

  it('draws the sections of the published design in order, without the hidden ones and the types it does not know', async () => {
    const hidden = { ...createSection('newsletter', 'n'), visible: false };
    const element = await render({
      storeDesign: {
        sections: [
          createSection('text', 't'),
          { id: 'x', type: 'countdown', settings: {} },
          hidden,
          createSection('header', 'h'),
        ],
      },
    });
    expect(drawn(element)).toEqual(['h', 't']);
    expect(element.querySelector('[data-store-section="h"] sa-site-header')).not.toBeNull();
  });

  it('draws the sample home while there is no source of the published design', async () => {
    TestBed.configureTestingModule({ imports: [Home] });
    await TestBed.inject(StorefrontService).load();
    const fixture = TestBed.createComponent(Home);
    await fixture.whenStable();
    expect(drawn(fixture.nativeElement as HTMLElement)).toEqual([
      'header',
      'carousel',
      'text',
      'catalog',
      'image-with-text',
      'collection-list',
      'product-carousel',
      'newsletter',
    ]);
  });

  it('paints the page in the mode of the store', async () => {
    const element = await render({
      storeDesign: { theme: { defaultMode: 'dark' }, sections: [createSection('text', 't')] },
    });
    expect(document.documentElement.classList.contains('dark')).toBe(true);
    expect(
      (element.querySelector('.store-page') as HTMLElement).style.getPropertyValue('--store-bg'),
    ).toBe('#161412');
  });
});
