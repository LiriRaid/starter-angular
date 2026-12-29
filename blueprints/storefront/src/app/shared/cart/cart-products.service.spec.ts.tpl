import { TestBed } from '@angular/core/testing';

import { CatalogSource } from '@shared/catalog/catalog.source';
import { CartProductsService } from './cart-products.service';

describe('CartProductsService', () => {
  const cartProducts = vi.fn(async (): Promise<unknown[]> => []);
  const setup = () => {
    TestBed.configureTestingModule({ providers: [{ provide: CatalogSource, useValue: { cartProducts } }] });
    return TestBed.inject(CartProductsService);
  };
  beforeEach(() => cartProducts.mockClear());

  it('pide al catálogo una sola vez cada producto de las líneas, sea cual sea su variante', async () => {
    await setup().products(['p1:S', 'p1:M', 'p2:Única']);
    expect(cartProducts).toHaveBeenCalledWith(['p1', 'p2']);
  });

  it('no pide nada con el carrito vacío', async () => {
    await expect(setup().products([])).resolves.toEqual([]);
    expect(cartProducts).not.toHaveBeenCalled();
  });

  it('explica el fallo con palabras que entiende el cliente', async () => {
    cartProducts.mockRejectedValueOnce(new Error('offline'));
    await expect(setup().products(['p1:S'])).rejects.toThrow('No se pudo leer el carrito');
  });
});
