import { PLATFORM_ID, REQUEST, TransferState, makeStateKey } from '@angular/core';
import { SITE_LOGO, SITE_NAME } from './store-site';
import { TestBed } from '@angular/core/testing';

import { createSection } from '@shared/store-design/store-design';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';
import { StoreDocumentSource, sanitizeStoreDocument } from './store-document';
import { STORE_MODE_KEY, StorefrontService } from './storefront.service';

const KEY = makeStateKey<unknown>('store-document');

const setUp = (stored: unknown, platform: 'browser' | 'server' = 'browser') => {
  const load = vi.fn(() => Promise.resolve(stored));
  TestBed.configureTestingModule({
    providers: [
      { provide: StoreDocumentSource, useValue: { load } },
      { provide: PLATFORM_ID, useValue: platform },
    ],
  });
  return {
    load,
    store: TestBed.inject(StorefrontService),
    transfer: TestBed.inject(TransferState),
  };
};

const root = document.documentElement;

describe('StorefrontService', () => {
  it('mantiene la marca fija de la tienda fuera de la cabecera configurable sin reescribir sus ajustes', async () => {
    const header = createSection('header', 'identity');
    const { store } = setUp({ storeDesign: { sections: [{ ...header, settings: { ...header.settings, brand: 'Marca configurada', logoUrl: '/store.svg' } }] } });
    document.title = 'El título de la página';
    await store.load();
    store.setMode('dark');
    expect(store.brand()).toBe(SITE_NAME);
    expect(store.logo()).toBe(SITE_LOGO);
    expect(document.title).toBe('El título de la página');
    expect(store.sections()[0]?.settings['brand']).toBe('Marca configurada');
    expect(store.sections()[0]?.settings['logoUrl']).toBe('/store.svg');
  });
  it('da a la página los valores de la aplicación (superficie y primario), para que globos, popovers y paneles tengan sus colores', async () => {
    root.style.removeProperty('--sa-surface-300');
    const { store } = setUp({ storeDesign: { sections: [] } });
    await store.load();
    expect(root.style.getPropertyValue('--sa-surface-300')).not.toBe('');
    expect(root.style.getPropertyValue('--sa-primary-color')).not.toBe('');
    expect(root.getAttribute('data-surface-color')).toBeTruthy();
  });

  it('dibuja en el servidor un modo guardado del visitante a partir de la cookie de preferencia', async () => {
    TestBed.configureTestingModule({
      providers: [
        {
          provide: REQUEST,
          useValue: new Request('https://ejemplo.com', { headers: { cookie: 'store-mode=dark' } }),
        },
      ],
    });
    const { store } = setUp({ storeDesign: { theme: { defaultMode: 'system', visitorSwitch: true }, sections: [] } }, 'server');
    await store.load();
    expect(store.mode()).toBe('dark');
    expect(root.getAttribute('data-store-mode')).toBe('dark');
    expect(root.getAttribute('data-store-preferred-mode')).toBe('dark');
  });

  it('no deja que una cookie anule una política publicada que desactiva el cambio por el visitante', async () => {
    TestBed.configureTestingModule({
      providers: [
        {
          provide: REQUEST,
          useValue: new Request('https://ejemplo.com', { headers: { cookie: 'store-mode=dark' } }),
        },
      ],
    });
    const { store } = setUp({ storeDesign: { theme: { defaultMode: 'light', visitorSwitch: false } } }, 'server');
    await store.load();
    expect(store.mode()).toBe('light');
  });
  it('muestra aparte un fallo de conexión y deja la tienda vacía', async () => {
    const { store, load } = setUp({});
    load.mockRejectedValue(new Error('offline'));
    await store.load();
    expect(store.sections()).toEqual([]);
    expect(store.loadFailed()).toBe(true);
  });

  it('puede reintentar un renderizado en servidor fallido y recuperarse sin mostrar la demostración', async () => {
    const { store, load, transfer } = setUp({});
    transfer.set(makeStateKey<boolean>('store-document-failed'), true);
    await store.load();
    expect(store.loadFailed()).toBe(true);
    expect(load).not.toHaveBeenCalled();
    load.mockResolvedValue({ storeDesign: { sections: [createSection('header', 'h')] } });
    await store.retry();
    expect(store.loadFailed()).toBe(false);
    expect(store.sections().map((section) => section.type)).toEqual(['header', 'chat']);
  });

  afterEach(() => {
    localStorage.clear();
    document.cookie = 'store-mode=; Path=/; Max-Age=0';
    vi.unstubAllGlobals();
    root.classList.remove('dark');
    root.removeAttribute('data-store-mode');
    root.removeAttribute('data-store-preferred-mode');
    root.removeAttribute('data-visitor-switch');
    root.removeAttribute('data-store-bg-light');
    root.removeAttribute('data-store-bg-dark');
    root.removeAttribute('style');
  });

  it('limpia lo que da la fuente: tipos desconocidos, colores malos y una paleta que no lo es', () => {
    const clean = sanitizeStoreDocument({
      storeDesign: {
        sections: [{ id: 'x', type: 'countdown' }, createSection('text', 't')],
        theme: { light: { background: 'red' } },
      },
      palette: 'nope',
    });
    expect(clean.storeDesign.sections.map((section) => section.id)).toEqual(['t']);
    expect(clean.storeDesign.theme.light).toEqual({});
    expect(sanitizeStoreDocument({}).storePalette).toEqual(INITIAL_THEME_PALETTE);
    expect(sanitizeStoreDocument({ storePalette: 'invalid', palette: 'nope' }).storePalette).toEqual(INITIAL_THEME_PALETTE);
  });

  it('toma la paleta de ecommerce del documento', () => {
    const storePalette = {
      primary: { custom: [{ key: 'store-red', label: 'Tienda roja', hex: '#dc2626' }] },
    };
    const saved = sanitizeStoreDocument({ storeDesign: {}, storePalette });
    expect(saved.storePalette.primary.custom[0]?.hex).toBe('#dc2626');
  });

  it('empieza vacío hasta que se carga el documento', () => {
    TestBed.configureTestingModule({ providers: [{ provide: StoreDocumentSource, useValue: { load: async () => ({}) } }] });
    expect(TestBed.inject(StorefrontService).sections()).toEqual([]);
  });

  it('en el servidor lee la fuente, entrega el documento al navegador y marca la página con el modo de la tienda', async () => {
    const stored = {
      storeDesign: {
        theme: { defaultMode: 'dark', visitorSwitch: true },
        sections: [createSection('text', 't')],
      },
    };
    const { store, transfer } = setUp(stored, 'server');
    await store.load();
    expect(transfer.get(KEY, null)).toEqual(stored);
    expect(root.getAttribute('data-store-mode')).toBe('dark');
    expect(root.hasAttribute('data-visitor-switch')).toBe(true);
    expect(root.getAttribute('data-store-bg-light')).toBe('#fbfaf8');
    expect(root.getAttribute('data-store-bg-dark')).toBe('#161412');
    expect(root.style.backgroundColor).not.toBe('');
    expect(root.classList.contains('dark')).toBe(true);
  });

  it('en el navegador toma el documento que entregó el servidor, sin volver a pedir la fuente', async () => {
    const { load, store, transfer } = setUp({ storeDesign: { sections: [] } });
    transfer.set(KEY, { storeDesign: { sections: [createSection('footer', 'n')] } });
    await store.load();
    expect(load).not.toHaveBeenCalled();
    expect(store.sections().map((section) => section.id)).toEqual(['n', 'chat']);
  });

  it('conserva el modo que eligió el visitante solo cuando la cabecera ofrece el interruptor', async () => {
    localStorage.setItem(STORE_MODE_KEY, 'dark');
    const { store } = setUp({
      storeDesign: { theme: { defaultMode: 'light', visitorSwitch: false } },
    });
    await store.load();
    expect(store.mode()).toBe('light');

    TestBed.resetTestingModule();
    const other = setUp({ storeDesign: { theme: { defaultMode: 'light', visitorSwitch: true } } });
    await other.store.load();
    expect(other.store.mode()).toBe('dark');
    expect(root.classList.contains('dark')).toBe(true);
  });

  it('guarda el modo que elige el visitante y pinta la página con él', async () => {
    const { store } = setUp({
      storeDesign: { theme: { defaultMode: 'dark', visitorSwitch: true } },
    });
    await store.load();
    store.setMode('light');
    expect(store.mode()).toBe('light');
    expect(store.look().mode).toBe('light');
    expect(localStorage.getItem(STORE_MODE_KEY)).toBe('light');
    expect(root.classList.contains('dark')).toBe(false);
  });
});
