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

  it('asks the catalogue once for each product of the lines, whatever its variant', async () => {
    await setup().products(['p1:S', 'p1:M', 'p2:Única']);
    expect(cartProducts).toHaveBeenCalledWith(['p1', 'p2']);
  });

  it('asks for nothing with an empty cart', async () => {
    await expect(setup().products([])).resolves.toEqual([]);
    expect(cartProducts).not.toHaveBeenCalled();
  });

  it('explains the failure in words the customer understands', async () => {
    cartProducts.mockRejectedValueOnce(new Error('offline'));
    await expect(setup().products(['p1:S'])).rejects.toThrow('No se pudo leer el carrito');
  });
});
