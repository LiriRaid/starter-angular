import { ApplicationRef, PLATFORM_ID } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { CART_STORAGE_KEY, CartService } from './cart.service';
import { AlertService } from '@shared/services/alert.service';

describe('CartService', () => {
  const create = (): CartService => TestBed.inject(CartService);
  /** Deja pasar el primer render: el carrito se lee del navegador después de hidratar, no antes. */
  const hydrate = (): void => TestBed.inject(ApplicationRef).tick();
  const stored = (): unknown => JSON.parse(localStorage.getItem(CART_STORAGE_KEY) ?? 'null');

  beforeEach(() => localStorage.clear());

  it('starts empty, so the header shows no number', () => {
    const cart = create();
    expect(cart.count()).toBe(0);
    expect(cart.lines()).toEqual([]);
  });

  it('counts the units in the cart, not the distinct products', () => {
    const cart = create();
    cart.add('camiseta', 2);
    cart.add('gorra');
    expect(cart.count()).toBe(3);
    expect(cart.lines()).toHaveLength(2);
  });

  it('adds up what is added of the same product, to a limit of 99 units', () => {
    const cart = create();
    cart.add('camiseta', 60);
    cart.add('camiseta', 60);
    expect(cart.lines()).toEqual([{ productId: 'camiseta', quantity: 99 }]);
  });

  it('says what happened: added, taken out and the limit', () => {
    const cart = create();
    const alerts = TestBed.inject(AlertService);
    const good = vi.spyOn(alerts, 'showSuccess');
    const careful = vi.spyOn(alerts, 'showWarning');
    cart.add('gorra', 98);
    expect(good).toHaveBeenCalledWith('Agregado al carrito', expect.any(String));
    cart.add('gorra', 5);
    expect(careful).toHaveBeenCalledWith('Llegaste al máximo', expect.any(String));
    cart.remove('gorra');
    expect(good).toHaveBeenCalledWith('Quitado del carrito', expect.any(String));
    good.mockClear();
    cart.remove('nada');
    expect(good).not.toHaveBeenCalled();
  });

  it('ignores an empty product, a zero amount and one that is not a whole number', () => {
    const cart = create();
    cart.add('', 1);
    cart.add('gorra', 0);
    cart.add('gorra', 1.5);
    cart.add('gorra', -2);
    expect(cart.count()).toBe(0);
  });

  it('sets the amount of a product, and a zero takes it out', () => {
    const cart = create();
    cart.add('gorra', 3);
    cart.setQuantity('gorra', 5);
    expect(cart.count()).toBe(5);
    cart.setQuantity('gorra', 0);
    expect(cart.lines()).toEqual([]);
  });

  it('takes a product out and empties the cart', () => {
    const cart = create();
    cart.add('gorra');
    cart.add('camiseta');
    cart.remove('gorra');
    expect(cart.lines().map((line) => line.productId)).toEqual(['camiseta']);
    cart.clear();
    expect(cart.count()).toBe(0);
  });

  it('keeps the cart in this browser', () => {
    const cart = create();
    hydrate();
    cart.add('gorra', 2);
    TestBed.inject(ApplicationRef).tick();
    expect(stored()).toEqual([{ productId: 'gorra', quantity: 2 }]);
  });

  it('brings back the cart of the last visit once the page is hydrated', () => {
    localStorage.setItem(CART_STORAGE_KEY, JSON.stringify([{ productId: 'gorra', quantity: 4 }]));
    const cart = create();
    expect(cart.count()).toBe(0);
    hydrate();
    expect(cart.count()).toBe(4);
  });

  it('keeps what was added before the page hydrated, joined to the cart of the last visit', () => {
    localStorage.setItem(CART_STORAGE_KEY, JSON.stringify([{ productId: 'gorra', quantity: 2 }]));
    const cart = create();
    cart.add('gorra');
    cart.add('camiseta', 3);
    hydrate();
    expect(cart.lines()).toEqual([
      { productId: 'gorra', quantity: 3 },
      { productId: 'camiseta', quantity: 3 },
    ]);
  });

  it('does not trust what is stored: it drops what is not a valid line and merges repeated ones', () => {
    localStorage.setItem(
      CART_STORAGE_KEY,
      JSON.stringify([
        { productId: 'gorra', quantity: 2 },
        { productId: 'gorra', quantity: 3 },
        { productId: '', quantity: 1 },
        { productId: 'x'.repeat(200), quantity: 1 },
        { productId: 'camiseta', quantity: 0 },
        { productId: 'media', quantity: 'muchas' },
        { productId: 'zapato', quantity: 500 },
        null,
        'texto',
      ]),
    );
    const cart = create();
    hydrate();
    expect(cart.lines()).toEqual([
      { productId: 'gorra', quantity: 5 },
      { productId: 'zapato', quantity: 99 },
    ]);
  });

  it('starts empty when what is stored is not a cart', () => {
    for (const bad of ['no es json', '{"a":1}', '42', 'null']) {
      localStorage.setItem(CART_STORAGE_KEY, bad);
      TestBed.resetTestingModule();
      const cart = create();
      hydrate();
      expect(cart.count()).toBe(0);
    }
  });

  it('follows a change made in another tab', () => {
    const cart = create();
    hydrate();
    localStorage.setItem(CART_STORAGE_KEY, JSON.stringify([{ productId: 'gorra', quantity: 7 }]));
    window.dispatchEvent(new StorageEvent('storage', { key: CART_STORAGE_KEY }));
    expect(cart.count()).toBe(7);
  });

  it('keeps working in memory when the browser does not let it store', () => {
    const cart = create();
    hydrate();
    const failing = vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new DOMException('full', 'QuotaExceededError');
    });
    expect(() => {
      cart.add('gorra');
      TestBed.inject(ApplicationRef).tick();
    }).not.toThrow();
    expect(cart.count()).toBe(1);
    failing.mockRestore();
  });

  it('does not touch the browser storage on the server', () => {
    localStorage.setItem(CART_STORAGE_KEY, JSON.stringify([{ productId: 'gorra', quantity: 4 }]));
    TestBed.configureTestingModule({ providers: [{ provide: PLATFORM_ID, useValue: 'server' }] });
    const cart = create();
    hydrate();
    cart.add('camiseta');
    TestBed.inject(ApplicationRef).tick();
    expect(cart.count()).toBe(1);
    expect(stored()).toEqual([{ productId: 'gorra', quantity: 4 }]);
  });
});
