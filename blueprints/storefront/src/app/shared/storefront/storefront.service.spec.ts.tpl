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
  it('keeps the fixed branding of the store outside the configurable Header without rewriting its settings', async () => {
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
  it('gives the application tokens (surface and primary) to the page, so tooltips, popovers and panels have their colours', async () => {
    root.style.removeProperty('--sa-surface-300');
    const { store } = setUp({ storeDesign: { sections: [] } });
    await store.load();
    expect(root.style.getPropertyValue('--sa-surface-300')).not.toBe('');
    expect(root.style.getPropertyValue('--sa-primary-color')).not.toBe('');
    expect(root.getAttribute('data-surface-color')).toBeTruthy();
  });

  it('renders a saved visitor mode on the server from the preference cookie', async () => {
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

  it('does not let a cookie override a published policy that disables visitor switching', async () => {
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
  it('shows a connection failure separately and keeps the storefront empty', async () => {
    const { store, load } = setUp({});
    load.mockRejectedValue(new Error('offline'));
    await store.load();
    expect(store.sections()).toEqual([]);
    expect(store.loadFailed()).toBe(true);
  });

  it('can retry a failed SSR render and recover without displaying the demo', async () => {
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

  it('cleans what the source gives: unknown types, bad colours and a palette that is not one', () => {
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

  it('takes the ecommerce palette of the document', () => {
    const storePalette = {
      primary: { custom: [{ key: 'store-red', label: 'Tienda roja', hex: '#dc2626' }] },
    };
    const saved = sanitizeStoreDocument({ storeDesign: {}, storePalette });
    expect(saved.storePalette.primary.custom[0]?.hex).toBe('#dc2626');
  });

  it('starts empty until the document is loaded', () => {
    TestBed.configureTestingModule({ providers: [{ provide: StoreDocumentSource, useValue: { load: async () => ({}) } }] });
    expect(TestBed.inject(StorefrontService).sections()).toEqual([]);
  });

  it('in the server reads the source, hands the document to the browser and marks the page with the mode of the store', async () => {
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

  it('in the browser takes the document the server handed over, without asking the source again', async () => {
    const { load, store, transfer } = setUp({ storeDesign: { sections: [] } });
    transfer.set(KEY, { storeDesign: { sections: [createSection('footer', 'n')] } });
    await store.load();
    expect(load).not.toHaveBeenCalled();
    expect(store.sections().map((section) => section.id)).toEqual(['n', 'chat']);
  });

  it('keeps the mode the visitor chose only when the header offers the switch', async () => {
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

  it('saves the mode the visitor picks and paints the page with it', async () => {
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
