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

  it('no tiene nada que deshacer hasta que algo cambia', async () => {
    const service = await start();
    expect(service.canUndo()).toBe(false);
    expect(service.undo()).toBeNull();
  });

  it('deshace solo la última acción, un paso por llamada, y dice cuál', async () => {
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

  it('recupera una sección que se eliminó', async () => {
    const service = await start();
    const section = service.add('text')!;
    service.remove(section.id);
    expect(types(service)).toEqual([]);
    expect(service.undo()).toBe('Eliminar sección');
    expect(types(service)).toEqual(['text']);
  });

  it('solo cambia lo que está en pantalla: no se guarda nada', async () => {
    const service = await start();
    service.add('text');
    service.undo();
    expect(store.save).not.toHaveBeenCalled();
  });

  it('deja de anunciar cambios sin guardar cuando vuelve a lo que estaba guardado', async () => {
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections: [createSection('text', 'a')] } } as never });
    expect(service.hasChanges()).toBe(false);
    service.add('carousel');
    expect(service.hasChanges()).toBe(true);
    service.undo();
    expect(service.hasChanges()).toBe(false);
  });

  it('puede recuperar un deshacer, y una acción nueva descarta lo deshecho', async () => {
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

  it('cuenta como una sola acción lo escrito en un campo dentro de un segundo', async () => {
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

  it('mantiene como acciones distintas las ediciones separadas por más de un segundo', async () => {
    const service = await start();
    const section = service.add('text')!;
    vi.advanceTimersByTime(5000);
    service.update(section.id, { heading: 'Hola' });
    vi.advanceTimersByTime(2000);
    service.update(section.id, { heading: 'Hola mundo' });
    service.undo();
    expect(service.sections()[0]?.settings['heading']).toBe('Hola');
  });

  it('no junta ediciones de campos distintos', async () => {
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

  it('no cuenta un cambio que no cambia nada', async () => {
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

  it('recuerda las últimas 50 acciones y no más', async () => {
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

  it('olvida su historial cuando se carga un diseño', async () => {
    const service = await start();
    service.add('text');
    service.load({ sections: [] });
    expect(service.canUndo()).toBe(false);
  });

  it('no deja una tarjeta abierta ni una página activa que ya no existen', async () => {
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
  it('rechaza una página cuya dirección es el nombre de una carpeta fija de imágenes', async () => {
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
