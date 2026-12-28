import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { createSection, type StoreSection } from '@shared/store-design/store-design';
import { FACTORY_STORE_LOOK } from '@shared/store-design/store-theme';
import { StoreAnnouncementSection } from './store-announcement-section';
import { StoreCarouselSection } from './store-carousel-section';
import { StoreImageBannerSection } from './store-image-banner-section';
import { StorePageFrame } from './store-page-frame';

/** La sección de fábrica con su foto de móvil, que es lo que cambia el diseño. */
const withMobile = (type: 'image-banner'): StoreSection => {
  const section = createSection(type, type);
  return { ...section, settings: { ...section.settings, imageUrl: '/a.jpg', mobileImageUrl: '/m.jpg' } };
};

/**
 * Al hidratar, el navegador repone por un instante la clase fija de cada elemento y las puestas por código desaparecen
 * hasta el siguiente repintado: lo que decide el diseño va en atributos, que no se tocan.
 */
describe('what decides the layout of the store is an attribute, not a class', () => {
  const render = async <T>(component: new () => T, inputs: Record<string, unknown>): Promise<HTMLElement> => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(component);
    for (const [name, value] of Object.entries(inputs)) fixture.componentRef.setInput(name, value);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  };

  it('the announcement that runs as a marquee', async () => {
    const element = await render(StoreAnnouncementSection, { section: createSection('announcement', 'a') });
    const bar = element.querySelector('.store-announcement')!;
    expect(bar.hasAttribute('data-marquee')).toBe(true);
    expect(bar.classList.contains('is-marquee')).toBe(false);
  });

  it('a banner and its pictures when there is one for the phone', async () => {
    const element = await render(StoreImageBannerSection, { section: withMobile('image-banner') });
    expect(element.querySelector('.store-image-banner')!.hasAttribute('data-narrow')).toBe(true);
    expect(element.querySelector('.has-narrow')).toBeNull();
  });

  it('a carousel with pictures for the phone', async () => {
    const section = createSection('carousel', 'c');
    const slides = (section.settings['slides'] as readonly Record<string, string>[]).map((slide) => ({ ...slide, imageUrl: '/a.jpg', mobileImageUrl: '/m.jpg' }));
    const element = await render(StoreCarouselSection, { section: { ...section, settings: { ...section.settings, slides } } });
    expect(element.querySelector('.store-carousel')!.hasAttribute('data-narrow')).toBe(true);
    expect(element.querySelector('.has-narrow')).toBeNull();
  });

  it('the page that uses the whole width', async () => {
    @Component({ imports: [StorePageFrame], template: '<__PREFIX__-store-page-frame [sections]="[]" [look]="look" [wide]="true">x</__PREFIX__-store-page-frame>' })
    class Host {
      protected readonly look = FACTORY_STORE_LOOK;
    }
    const element = await render(Host, {});
    const body = element.querySelector('.store-page-body')!;
    expect(body.hasAttribute('data-wide')).toBe(true);
    expect(body.classList.contains('is-wide')).toBe(false);
  });
});
