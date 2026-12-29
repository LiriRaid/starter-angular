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

  it('empieza vacío, así la cabecera no muestra número', () => {
    const cart = create();
    expect(cart.count()).toBe(0);
    expect(cart.lines()).toEqual([]);
  });

  it('cuenta las unidades del carrito, no los productos distintos', () => {
    const cart = create();
    cart.add('camiseta', 2);
    cart.add('gorra');
    expect(cart.count()).toBe(3);
    expect(cart.lines()).toHaveLength(2);
  });

  it('suma lo que se añade del mismo producto, hasta un límite de 99 unidades', () => {
    const cart = create();
    cart.add('camiseta', 60);
    cart.add('camiseta', 60);
    expect(cart.lines()).toEqual([{ productId: 'camiseta', quantity: 99 }]);
  });

  it('dice qué pasó: añadido, quitado y el límite', () => {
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

  it('ignora un producto vacío, una cantidad cero y una que no sea un número entero', () => {
    const cart = create();
    cart.add('', 1);
    cart.add('gorra', 0);
    cart.add('gorra', 1.5);
    cart.add('gorra', -2);
    expect(cart.count()).toBe(0);
  });

  it('pone la cantidad de un producto, y un cero lo quita', () => {
    const cart = create();
    cart.add('gorra', 3);
    cart.setQuantity('gorra', 5);
    expect(cart.count()).toBe(5);
    cart.setQuantity('gorra', 0);
    expect(cart.lines()).toEqual([]);
  });

  it('quita un producto y vacía el carrito', () => {
    const cart = create();
    cart.add('gorra');
    cart.add('camiseta');
    cart.remove('gorra');
    expect(cart.lines().map((line) => line.productId)).toEqual(['camiseta']);
    cart.clear();
    expect(cart.count()).toBe(0);
  });

  it('guarda el carrito en este navegador', () => {
    const cart = create();
    hydrate();
    cart.add('gorra', 2);
    TestBed.inject(ApplicationRef).tick();
    expect(stored()).toEqual([{ productId: 'gorra', quantity: 2 }]);
  });

  it('recupera el carrito de la última visita cuando la página se hidrata', () => {
    localStorage.setItem(CART_STORAGE_KEY, JSON.stringify([{ productId: 'gorra', quantity: 4 }]));
    const cart = create();
    expect(cart.count()).toBe(0);
    hydrate();
    expect(cart.count()).toBe(4);
  });

  it('conserva lo añadido antes de que la página se hidratara, unido al carrito de la última visita', () => {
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

  it('no se fía de lo guardado: descarta lo que no es una línea válida y junta las repetidas', () => {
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

  it('empieza vacío cuando lo guardado no es un carrito', () => {
    for (const bad of ['no es json', '{"a":1}', '42', 'null']) {
      localStorage.setItem(CART_STORAGE_KEY, bad);
      TestBed.resetTestingModule();
      const cart = create();
      hydrate();
      expect(cart.count()).toBe(0);
    }
  });

  it('sigue un cambio hecho en otra pestaña', () => {
    const cart = create();
    hydrate();
    localStorage.setItem(CART_STORAGE_KEY, JSON.stringify([{ productId: 'gorra', quantity: 7 }]));
    window.dispatchEvent(new StorageEvent('storage', { key: CART_STORAGE_KEY }));
    expect(cart.count()).toBe(7);
  });

  it('sigue funcionando en memoria cuando el navegador no deja guardar', () => {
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

  it('no toca el almacenamiento del navegador en el servidor', () => {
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
