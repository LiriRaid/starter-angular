import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import {
  DesignPreferencesService,
  type DesignPreferences,
} from '@core/design-preferences/design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from '@core/design-preferences/design-preferences.store';
import { createSection } from './store-design';
import { StoreDesignService } from './store-design.service';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: DesignPreferences) => ({ version: 'v1', preferences }));
}

describe('StoreDesignService · deshacer la última acción', () => {
  let store: FakeStore;

  const start = async (document: DesignPreferencesDocument | null = null): Promise<StoreDesignService> => {
    store = new FakeStore();
    store.document = document;
    TestBed.configureTestingModule({ providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }] });
    await TestBed.inject(DesignPreferencesService).initialize();
    return TestBed.inject(StoreDesignService);
  };
  const types = (service: StoreDesignService): string[] => service.sections().map((section) => section.type);

  beforeEach(() => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date('2026-12-21T12:00:00Z'));
  });
  afterEach(() => vi.useRealTimers());

  it('has nothing to undo until something changes', async () => {
    const service = await start();
    expect(service.canUndo()).toBe(false);
    expect(service.undo()).toBeNull();
  });

  it('undoes only the last action, one step per call, and says which one', async () => {
    const service = await start();
    service.add('text');
    service.add('carousel');
    expect(types(service)).toEqual(['text', 'carousel']);

    expect(service.undo()).toBe('Agregar sección');
    expect(types(service)).toEqual(['text']);
    expect(service.undo()).toBe('Agregar sección');
    expect(types(service)).toEqual([]);
    expect(service.canUndo()).toBe(false);
  });

  it('brings back a section that was deleted', async () => {
    const service = await start();
    const section = service.add('text')!;
    service.remove(section.id);
    expect(types(service)).toEqual([]);
    expect(service.undo()).toBe('Eliminar sección');
    expect(types(service)).toEqual(['text']);
  });

  it('only changes what is on screen: nothing is saved', async () => {
    const service = await start();
    service.add('text');
    service.undo();
    expect(store.save).not.toHaveBeenCalled();
  });

  it('stops reporting unsaved changes once it is back at what was saved', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('text', 'a')] } } as never });
    expect(service.hasChanges()).toBe(false);
    service.add('carousel');
    expect(service.hasChanges()).toBe(true);
    service.undo();
    expect(service.hasChanges()).toBe(false);
  });

  it('can take back an undo, and a new action drops what was undone', async () => {
    const service = await start();
    service.add('text');
    service.undo();
    expect(service.canRedo()).toBe(true);
    expect(service.redo()).toBe('Agregar sección');
    expect(types(service)).toEqual(['text']);
    expect(service.canRedo()).toBe(false);

    service.undo();
    service.add('carousel');
    expect(service.canRedo()).toBe(false);
    expect(service.redo()).toBeNull();
  });

  it('counts what is typed in one field within a second as a single action', async () => {
    const service = await start();
    const section = service.add('text')!;
    const original = section.settings['heading'];
    vi.advanceTimersByTime(5000);
    service.update(section.id, { heading: 'H' });
    vi.advanceTimersByTime(300);
    service.update(section.id, { heading: 'Ho' });
    vi.advanceTimersByTime(300);
    service.update(section.id, { heading: 'Hol' });
    expect(service.undo()).toBe('Editar sección');
    expect(service.sections()[0]?.settings['heading']).toBe(original);
    expect(types(service)).toEqual(['text']);
  });

  it('keeps edits separated by more than a second as different actions', async () => {
    const service = await start();
    const section = service.add('text')!;
    vi.advanceTimersByTime(5000);
    service.update(section.id, { heading: 'Hola' });
    vi.advanceTimersByTime(2000);
    service.update(section.id, { heading: 'Hola mundo' });
    service.undo();
    expect(service.sections()[0]?.settings['heading']).toBe('Hola');
  });

  it('does not merge edits of different fields', async () => {
    const service = await start();
    const section = service.add('text')!;
    const originalBody = section.settings['body'];
    vi.advanceTimersByTime(5000);
    service.update(section.id, { heading: 'Título' });
    service.update(section.id, { body: 'Cuerpo' });
    service.undo();
    expect(service.sections()[0]?.settings['heading']).toBe('Título');
    expect(service.sections()[0]?.settings['body']).toBe(originalBody);
  });

  it('does not count a change that changes nothing', async () => {
    const service = await start();
    const first = service.add('text')!;
    service.add('carousel');
    const before = service.undo();
    service.redo();
    service.reorder(service.sections().map((section) => section.id));
    expect(before).toBe('Agregar sección');
    expect(service.undo()).toBe('Agregar sección');
    expect(first.id).toBe(service.sections()[0]!.id);
  });

  it('remembers the last 50 actions and no more', async () => {
    const service = await start();
    const section = service.add('text')!;
    for (let i = 0; i < 60; i++) {
      vi.advanceTimersByTime(2000);
      service.update(section.id, { heading: `t${i}` });
    }
    let undone = 0;
    while (service.undo()) undone++;
    expect(undone).toBe(50);
  });

  it('forgets its history when a design is loaded', async () => {
    const service = await start();
    service.add('text');
    service.load({ sections: [] });
    expect(service.canUndo()).toBe(false);
  });

  it('does not leave an open card or an active page that no longer exist', async () => {
    const service = await start();
    const section = service.add('text')!;
    expect(service.openId()).toBe(section.id);
    service.undo();
    expect(service.openId()).toBeNull();

    expect(service.savePage('Ofertas', 'ofertas')).toBeNull();
    const page = service.pages().find((item) => item.slug === 'ofertas')!;
    expect(service.activePageId()).toBe(page.id);
    service.undo();
    expect(service.pages().some((item) => item.slug === 'ofertas')).toBe(false);
    expect(service.activePageId()).toBe('home');
  });
});

describe('StoreDesignService · páginas', () => {
  it('refuses a page whose address is the name of a fixed image folder', async () => {
    const store = new FakeStore();
    TestBed.configureTestingModule({ providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }] });
    await TestBed.inject(DesignPreferencesService).initialize();
    const service = TestBed.inject(StoreDesignService);
    for (const slug of ['logo', 'brands', 'collections']) {
      expect(service.savePage('Una página', slug)).toMatch(/reservada|carpeta/i);
    }
    expect(service.canUndo()).toBe(false);
  });
});
