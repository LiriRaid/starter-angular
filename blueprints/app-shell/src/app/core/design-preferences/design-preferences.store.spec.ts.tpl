import { TestBed } from '@angular/core/testing';
import { DEFAULT_DESIGN_PREFERENCES } from './design-preferences.service';
import { DESIGN_PREFERENCES_STORE, MemoryDesignPreferencesStore } from './design-preferences.store';

describe('MemoryDesignPreferencesStore', () => {
  it('es el almacén que tiene un proyecto hasta que conecta el suyo', () => {
    expect(TestBed.inject(DESIGN_PREFERENCES_STORE)).toBeInstanceOf(MemoryDesignPreferencesStore);
  });

  it('no tiene nada que cargar antes de que se guarde algo', async () => {
    expect(await new MemoryDesignPreferencesStore().load()).toBeNull();
  });

  it('conserva lo guardado, con una versión nueva cada vez, solo en memoria', async () => {
    const store = new MemoryDesignPreferencesStore();
    const first = await store.save({ ...DEFAULT_DESIGN_PREFERENCES, radius: 'sharp' });
    const second = await store.save({ ...DEFAULT_DESIGN_PREFERENCES, radius: 'rounded' });
    expect(second.version).not.toBe(first.version);
    expect(await store.load()).toEqual(second);
    expect((await store.load())?.preferences).toMatchObject({ radius: 'rounded' });
  });

  it('guarda los valores de los componentes en el mismo documento, con el resto de las preferencias', async () => {
    const store = new MemoryDesignPreferencesStore();
    const componentDefaults = { button: { size: 'small' }, input: { variant: 'in' } };
    const saved = await store.save({ ...DEFAULT_DESIGN_PREFERENCES, componentDefaults });
    expect(saved.version).toBe((await store.load())?.version);
    expect((await store.load())?.preferences).toMatchObject({
      radius: 'default',
      componentDefaults,
    });
  });

  it('deja guardar a todos', () => {
    expect(new MemoryDesignPreferencesStore().canSave()).toBe(true);
  });

  it('no usa el almacenamiento del navegador', async () => {
    const setItem = vi.spyOn(Storage.prototype, 'setItem');
    await new MemoryDesignPreferencesStore().save(DEFAULT_DESIGN_PREFERENCES);
    expect(setItem).not.toHaveBeenCalled();
    setItem.mockRestore();
  });
});
