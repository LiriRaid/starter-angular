import { DeferBlockState, TestBed, type ComponentFixture } from '@angular/core/testing';

import { createSection, sanitizeStoreDesign, sectionSizeVariables, type StoreSection } from '@shared/store-design/store-design';
import { StoreAnnouncementSection } from './store-announcement-section';
import { StoreSections } from './store-sections';

describe('sizes per device', () => {
  const clean = (section: object): StoreSection => sanitizeStoreDesign({ sections: [section] }).sections[0]!;

  it('keeps the chosen mobile sizes of the roles of the type, and drops the rest', () => {
    const section = clean({ ...createSection('text', 't'), mobileSizes: { heading: 'subtitle-3', text: 'nope', logo: 'sm' } });
    expect(section.mobileSizes).toEqual({ heading: 'subtitle-3' });
    expect(sectionSizeVariables(section)['--store-heading-size-mobile']).toBe('var(--font-size-subtitle-3)');
    expect(sectionSizeVariables(section)['--store-heading-size']).toBe('var(--font-size-subtitle-2)');
    expect(clean(createSection('text', 't')).mobileSizes).toBeUndefined();
  });

  it('marks on the section which roles have their own mobile size', async () => {
    const fixture = TestBed.createComponent(StoreSections);
    fixture.componentRef.setInput('sections', [{ ...createSection('text', 't'), mobileSizes: { heading: 'subtitle-3', buttons: 'small' } }, createSection('gallery', 'g')]);
    fixture.componentRef.setInput('preview', true);
    fixture.componentRef.setInput('previewDevice', 'mobile');
    await fixture.whenStable();
    for (const block of await fixture.getDeferBlocks()) await block.render(DeferBlockState.Complete);
    const element = fixture.nativeElement as HTMLElement;
    expect(element.getAttribute('data-preview-device')).toBe('mobile');
    expect(element.querySelector('[data-store-section="t"]')?.getAttribute('data-mobile-sizes')).toBe('heading buttons');
    expect(element.querySelector('[data-store-section="g"]')?.hasAttribute('data-mobile-sizes')).toBe(false);
  });
});

describe('several announcements', () => {
  let fixture: ComponentFixture<StoreAnnouncementSection>;
  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const items = (): HTMLElement[] => Array.from(element().querySelectorAll<HTMLElement>('.store-announcement-item'));
  const messages = [
    { message: 'Nueva colección', linkLabel: 'Ver novedades', linkHref: '/new-arrivals' },
    { message: 'Black Friday', linkLabel: 'Ver ofertas', linkHref: '/store' },
  ];

  const render = async (animation: string): Promise<void> => {
    const section = createSection('announcement', 'a');
    fixture = TestBed.createComponent(StoreAnnouncementSection);
    fixture.componentRef.setInput('section', { ...section, settings: { ...section.settings, animation, messages } });
    await fixture.whenStable();
  };

  afterEach(() => vi.useRealTimers());

  it('stays on the announcement while its link has the focus, even if the pointer comes and goes', async () => {
    vi.useFakeTimers({ toFake: ['setInterval', 'clearInterval'] });
    await render('none');
    const bar = element().querySelector('.store-announcement')!;
    element().querySelector('a')!.dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
    bar.dispatchEvent(new Event('pointerenter'));
    bar.dispatchEvent(new Event('pointerleave'));
    await vi.advanceTimersByTimeAsync(10000);
    await fixture.whenStable();
    expect(items()[0]!.hidden).toBe(false);
  });

  it('turns the single announcement saved before into a list of one', () => {
    const [section] = sanitizeStoreDesign({ sections: [{ id: 'a', type: 'announcement', settings: { message: 'Envíos', linkLabel: 'Ver', linkHref: '/store' } }] }).sections;
    expect(section!.settings['messages']).toEqual([{ message: 'Envíos', linkLabel: 'Ver', linkHref: '/store' }]);
  });

  it('writes with the text colour chosen for the section, and with the one of the button without it', async () => {
    await render('none');
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent).join('');
    expect(styles).toMatch(/\.store-announcement[^{]*\{[^}]*color: var\(--store-chosen-text, var\(--store-on-primary\)\)/);
  });

  it('runs all of them in a row in the marquee, each read once', async () => {
    await render('marquee');
    const read = items().filter((item) => !item.hasAttribute('aria-hidden'));
    expect(read.map((item) => item.querySelector('span')?.textContent)).toEqual(['Nueva colección', 'Black Friday']);
    expect(read.map((item) => item.querySelector('a')?.getAttribute('href'))).toEqual(['/new-arrivals', '/store']);
    expect(items().length % 4).toBe(0);
    expect(element().querySelectorAll('a:not([tabindex="-1"])')).toHaveLength(2);
  });

  it('shows one at a time and changes every five seconds, holding still while pointed at', async () => {
    vi.useFakeTimers({ toFake: ['setInterval', 'clearInterval'] });
    await render('none');
    const shown = (): (string | undefined)[] => items().filter((item) => !item.hidden).map((item) => item.querySelector('span')?.textContent ?? undefined);
    expect(shown()).toEqual(['Nueva colección']);
    await vi.advanceTimersByTimeAsync(5000);
    await fixture.whenStable();
    expect(shown()).toEqual(['Black Friday']);
    element().querySelector('.store-announcement')!.dispatchEvent(new Event('pointerenter'));
    await vi.advanceTimersByTimeAsync(10000);
    await fixture.whenStable();
    expect(shown()).toEqual(['Black Friday']);
    element().querySelector('.store-announcement')!.dispatchEvent(new Event('pointerleave'));
    await vi.advanceTimersByTimeAsync(5000);
    await fixture.whenStable();
    expect(shown()).toEqual(['Nueva colección']);
  });
});
