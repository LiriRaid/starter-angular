import { PLATFORM_ID, TransferState, makeStateKey } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { createSection } from '@core/store-design/store-design';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';
import {
  SAMPLE_STORE_DOCUMENT,
  STORE_DOCUMENT_SOURCE,
  sanitizeStoreDocument,
} from './store-document';
import { STORE_MODE_KEY, StorefrontService } from './storefront.service';

const KEY = makeStateKey<unknown>('store-document');

const setUp = (stored: unknown, platform: 'browser' | 'server' = 'browser') => {
  const load = vi.fn(() => Promise.resolve(stored));
  TestBed.configureTestingModule({
    providers: [
      { provide: STORE_DOCUMENT_SOURCE, useValue: { load } },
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
  afterEach(() => {
    localStorage.clear();
    vi.unstubAllGlobals();
    root.classList.remove('dark', 'store-mode-pending');
    root.removeAttribute('data-store-mode');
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
    expect(
      sanitizeStoreDocument({ storePalette: 'invalid', palette: 'nope' }).backofficePalette,
    ).toEqual(INITIAL_THEME_PALETTE);
  });

  it('uses separate ecommerce and backoffice palettes, with a legacy fallback for old documents', () => {
    const storePalette = {
      primary: { custom: [{ key: 'store-red', label: 'Tienda roja', hex: '#dc2626' }] },
    };
    const backofficePalette = {
      primary: { custom: [{ key: 'bo-blue', label: 'Backoffice azul', hex: '#2563eb' }] },
    };
    const saved = sanitizeStoreDocument({ storeDesign: {}, storePalette, backofficePalette });
    expect(saved.storePalette.primary.custom[0]?.hex).toBe('#dc2626');
    expect(saved.backofficePalette.primary.custom[0]?.hex).toBe('#2563eb');
    expect(
      sanitizeStoreDocument({ palette: backofficePalette }).storePalette.primary.custom[0]?.hex,
    ).toBe('#2563eb');
  });

  it('starts with the sample document, whose header offers the switch between light and dark', () => {
    TestBed.configureTestingModule({});
    expect(TestBed.inject(StorefrontService).sections()).toEqual(
      SAMPLE_STORE_DOCUMENT.storeDesign.sections,
    );
    expect(SAMPLE_STORE_DOCUMENT.storeDesign.theme.visitorSwitch).toBe(true);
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
    transfer.set(KEY, { storeDesign: { sections: [createSection('newsletter', 'n')] } });
    await store.load();
    expect(load).not.toHaveBeenCalled();
    expect(store.sections().map((section) => section.id)).toEqual(['n']);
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

  it('shows the page the script of index.html hid two frames after it painted, once it has its mode without animating', async () => {
    const frames: FrameRequestCallback[] = [];
    vi.stubGlobal('requestAnimationFrame', (callback: FrameRequestCallback) =>
      frames.push(callback),
    );
    // Un frame corre todo lo que se pidió antes de él, como el navegador; lo pedido durante él espera al siguiente.
    const nextFrame = (): void => frames.splice(0).forEach((callback) => callback(0));
    root.classList.add('store-mode-pending');
    const { store } = setUp({ storeDesign: { theme: { defaultMode: 'light' } } });
    await store.load();
    TestBed.tick();
    expect(root.classList.contains('store-mode-pending')).toBe(true);
    nextFrame();
    expect(root.classList.contains('store-mode-pending')).toBe(true);
    nextFrame();
    expect(root.classList.contains('store-mode-pending')).toBe(false);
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
