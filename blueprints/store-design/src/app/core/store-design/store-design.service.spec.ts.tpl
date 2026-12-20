import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { DesignPreferencesService, type DesignPreferences } from '@core/design-preferences/design-preferences.service';
import { DESIGN_PREFERENCES_STORE, type DesignPreferencesDocument, type DesignPreferencesStore } from '@core/design-preferences/design-preferences.store';
import { MAX_SECTIONS, createSection } from './store-design';
import { StoreDesignService } from './store-design.service';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  readonly saves: DesignPreferences[] = [];
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: DesignPreferences) => {
    this.saves.push(preferences);
    return { version: `v${this.saves.length}`, preferences };
  });
}

describe('StoreDesignService', () => {
  let store: FakeStore;
  let preferences: DesignPreferencesService;

  const start = async (document: DesignPreferencesDocument | null = null): Promise<StoreDesignService> => {
    store = new FakeStore();
    store.document = document;
    TestBed.configureTestingModule({ providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }] });
    preferences = TestBed.inject(DesignPreferencesService);
    await preferences.initialize();
    return TestBed.inject(StoreDesignService);
  };

  const ids = (service: StoreDesignService): string[] => service.sections().map((section) => section.id);

  it('starts empty when the platform has no design of the store', async () => {
    const service = await start();
    expect(service.sections()).toEqual([]);
    expect(preferences.hasChanges()).toBe(false);
  });

  it('reads the sections saved in the document of the design preferences, cleaned', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('text', 'a'), { id: 'b', type: 'unknown' }] } } });
    expect(ids(service)).toEqual(['a']);
  });

  it('adds a section of a type at the end and opens it', async () => {
    const service = await start();
    const added = service.add('carousel');
    expect(service.sections().at(-1)?.id).toBe(added?.id);
    expect(service.sections().at(-1)?.type).toBe('carousel');
    expect(service.openId()).toBe(added?.id);
    expect(preferences.hasChanges()).toBe(true);
  });

  it('moves, duplicates, hides and removes sections', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: ['a', 'b', 'c'].map((id) => createSection('text', id)) } } });
    service.reorder(['c', 'a', 'b']);
    expect(ids(service)).toEqual(['c', 'a', 'b']);
    const copy = service.duplicate('a');
    expect(ids(service)).toEqual(['c', 'a', copy?.id, 'b']);
    service.toggleVisible('b');
    expect(service.sections().find((section) => section.id === 'b')?.visible).toBe(false);
    service.remove('c');
    expect(ids(service)).toEqual(['a', copy?.id, 'b']);
  });

  it('has one header at most, always first: adding it again opens it, and it is not duplicated nor moved', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('text', 'a')] } } });
    const header = service.add('header');
    expect(ids(service)).toEqual([header?.id, 'a']);
    service.openId.set(null);
    expect(service.add('header')?.id).toBe(header?.id);
    expect(service.openId()).toBe(header?.id);
    expect(service.duplicate(String(header?.id))?.id).toBe(header?.id);
    service.reorder(['a', String(header?.id)]);
    expect(ids(service)).toEqual([header?.id, 'a']);
  });

  it('adds and duplicates nothing at the limit, instead of dropping the last section', async () => {
    const sections = Array.from({ length: MAX_SECTIONS }, (_, index) => createSection('text', `s${index}`));
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections } } });
    const before = ids(service);
    expect(service.isFull()).toBe(true);
    expect(service.add('header')).toBeUndefined();
    expect(service.duplicate('s0')).toBeUndefined();
    expect(ids(service)).toEqual(before);
  });

  it('ignores an order that does not have the same sections', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: ['a', 'b'].map((id) => createSection('text', id)) } } });
    service.reorder(['b']);
    expect(ids(service)).toEqual(['a', 'b']);
  });

  it('updates a setting of a section and keeps it valid', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('catalog', 'a')] } } });
    service.update('a', { heading: 'Nuevos', limit: 500 });
    expect(service.sections()[0]?.settings).toMatchObject({ heading: 'Nuevos', limit: 24 });
  });

  it('saves the sections with the design preferences and resets them to none', async () => {
    const service = await start();
    service.add('text');
    await preferences.save();
    expect(store.saves[0]).toMatchObject({ storeDesign: { version: 1, sections: [{ type: 'text' }] } });
    expect(preferences.hasChanges()).toBe(false);
    await preferences.reset();
    expect(service.sections()).toEqual([]);
  });

  it('says that nothing is left to save once it is saved', async () => {
    const service = await start();
    expect(preferences.hasChanges()).toBe(false);
    service.add('text');
    expect(preferences.hasChanges()).toBe(true);
    await preferences.save();
    expect(preferences.hasChanges()).toBe(false);
  });

  it('keeps the colours of the store and of a section, saves them and resets them', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('text', 'a'), createSection('text', 'b')] } } });
    service.setPartColor('light', 'background', 'surface:slate');
    service.setPartColor('dark', 'primary', 'primary:blue');
    service.setTheme({ defaultMode: 'dark', visitorSwitch: false });
    service.setSectionColor('a', 'background', 'surface:zinc');
    service.setSectionColor('a', 'text', 'surface:slate');
    service.setSectionColor('a', 'text', undefined);
    service.toggleVisible('b');
    expect(service.theme()).toEqual({ defaultMode: 'dark', visitorSwitch: false, light: { background: 'surface:slate' }, dark: { primary: 'primary:blue' } });
    expect(service.sections().map((section) => section.colors)).toEqual([{ background: 'surface:zinc' }, undefined]);
    await preferences.save();
    expect(store.saves[0]).toMatchObject({ storeDesign: { theme: { defaultMode: 'dark', visitorSwitch: false }, sections: [{ colors: { background: 'surface:zinc' } }, {}] } });
    service.setSectionColor('a', 'background', undefined);
    service.setPartColor('light', 'background', undefined);
    expect(service.sections()[0]?.colors).toBeUndefined();
    expect(service.theme().light).toEqual({});
    await preferences.reset('store-appearance');
    expect(service.theme()).toEqual({ defaultMode: 'system', visitorSwitch: true, light: {}, dark: {} });
  });

  it('keeps the size chosen for a role of a section, and saves it', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('header', 'h')] } } });
    service.setSectionSize('h', 'links', 'body-2');
    service.setSectionSize('h', 'buttons', 'large');
    service.setSectionSize('h', 'heading', 'tittle-1');
    expect(service.sections()[0]?.sizes).toEqual({ links: 'body-2', buttons: 'large' });
    await preferences.save();
    expect(store.saves[0]).toMatchObject({ storeDesign: { sections: [{ sizes: { links: 'body-2', buttons: 'large' } }] } });
  });

  it('saves separate image framing for desktop and mobile with the design', async () => {
    const section = createSection('image-banner', 'hero');
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [section] } } });
    const image = String(service.sections()[0]?.settings['imageUrl']);
    service.setImageFocus('hero', image, 'desktop', { x: 20, y: 70 });
    service.setImageFocus('hero', image, 'mobile', { x: 80, y: 30 });
    await preferences.save();
    expect(store.saves[0]).toMatchObject({ storeDesign: { sections: [{ framing: { [image]: { desktop: { x: 20, y: 70 }, mobile: { x: 80, y: 30 } } } }] } });
  });

  it('shows the mode the store opens with until another one is looked at', async () => {
    const service = await start();
    service.setTheme({ defaultMode: 'dark' });
    expect(service.look().mode).toBe('dark');
    service.showMode('light');
    expect(service.look().mode).toBe('light');
    // The preview changes in one frame: the colour transitions stay at 0 s meanwhile.
    expect(document.documentElement.classList.contains('theme-switching')).toBe(true);
    expect(service.theme().defaultMode).toBe('dark');
    service.setTheme({ defaultMode: 'light' });
    expect(service.look().mode).toBe('light');
    service.showMode('dark');
    service.setTheme({ defaultMode: 'dark' });
    expect(service.look().mode).toBe('dark');
  });

  it('shows the mode of this browser while the store follows the system', async () => {
    const dark = vi.spyOn(window, 'matchMedia').mockReturnValue({ matches: true, addEventListener: vi.fn(), removeEventListener: vi.fn() } as unknown as MediaQueryList);
    const service = await start();
    expect(service.theme().defaultMode).toBe('system');
    expect(service.look().mode).toBe('dark');
    service.setTheme({ defaultMode: 'light' });
    expect(service.look().mode).toBe('light');
    service.showMode('light');
    service.setTheme({ defaultMode: 'system' });
    expect(service.look().mode).toBe('dark');
    dark.mockRestore();
  });

  describe('a photo that is not in a storage yet', () => {
    const slide = (imageUrl: string, heading: string) => ({ imageUrl, heading, body: '' });
    const savedSettings = (save: number, section: number): Record<string, unknown> | undefined =>
      (store.saves[save] as unknown as { storeDesign: { sections: { settings: Record<string, unknown> }[] } }).storeDesign.sections[section]?.settings;
    const banner = { ...createSection('image-banner', 'a'), settings: { imageUrl: 'https://cdn.test/a.webp' } };

    it('keeps the saved image framing when a temporary replacement cannot be persisted', async () => {
      const original = { ...banner, framing: { 'https://cdn.test/a.webp': { desktop: { x: 20, y: 80 } } } };
      const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [original] } } });
      service.update('a', { imageUrl: 'blob:http://localhost/temporary' });
      service.setImageFocus('a', 'blob:http://localhost/temporary', 'desktop', { x: 75, y: 25 });
      await preferences.save();
      expect(store.saves[0]).toMatchObject({ storeDesign: { sections: [{ settings: { imageUrl: 'https://cdn.test/a.webp' }, framing: { 'https://cdn.test/a.webp': { desktop: { x: 20, y: 80 } } } }] } });
    });

    it('is shown, but the image it replaced is the one that is saved, however many times it changes', async () => {
      const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [banner] } } });
      service.update('a', { imageUrl: 'blob:http://localhost/1' });
      await preferences.save();
      expect(service.sections()[0]?.settings['imageUrl']).toBe('blob:http://localhost/1');
      expect(preferences.hasChanges()).toBe(false);
      service.update('a', { imageUrl: 'blob:http://localhost/2' });
      await preferences.save();
      expect([0, 1].map((save) => savedSettings(save, 0)?.['imageUrl'])).toEqual(['https://cdn.test/a.webp', 'https://cdn.test/a.webp']);
    });

    it('keeps the image of its own item when the list is reordered', async () => {
      const carousel = { ...createSection('carousel', 'b'), settings: { slides: [slide('/uno.webp', 'Uno'), slide('/dos.webp', 'Dos')] } };
      const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [carousel] } } });
      service.update('b', { slides: [slide('blob:http://localhost/1', 'Uno'), slide('/dos.webp', 'Dos')] });
      service.update('b', { slides: [slide('/dos.webp', 'Dos'), slide('blob:http://localhost/1', 'Uno')] });
      await preferences.save();
      expect(savedSettings(0, 0)?.['slides']).toEqual([slide('/dos.webp', 'Dos'), slide('/uno.webp', 'Uno')]);
    });

    it('leaves no image where there was none, and removing it removes the one before too', async () => {
      const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('header', 'h'), banner] } } });
      service.update('h', { logoUrl: 'blob:http://localhost/logo' });
      service.update('a', { imageUrl: 'blob:http://localhost/1' });
      service.update('a', { imageUrl: '' });
      await preferences.save();
      expect(savedSettings(0, 0)?.['logoUrl']).toBe('');
      expect(savedSettings(0, 1)?.['imageUrl']).toBe('');
    });
  });
});
