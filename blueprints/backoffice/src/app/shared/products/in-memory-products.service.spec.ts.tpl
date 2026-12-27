import { TestBed } from '@angular/core/testing';

import { InMemoryProductsService } from './in-memory-products.service';
import { STOCK_CHANGED, type AdminProduct, type ProductInput } from './products.service';

describe('InMemoryProductsService', () => {
  const input = (product: AdminProduct, sizes: ProductInput['sizes']): ProductInput => ({ ...product, sizes, brandId: null, categoryId: product.categoryId, typeId: null });

  it('does not put back what was sold while the product was being edited', async () => {
    TestBed.configureTestingModule({ providers: [InMemoryProductsService] });
    const products = TestBed.inject(InMemoryProductsService);
    await products.load();
    const product = products.products().find((each) => each.sizes.some((size) => size.stock > 1))!;
    const { size, stock } = product.sizes.find((each) => each.stock > 1)!;
    const seen = product.sizes.map((each) => ({ size: each.size, stock: each.stock, from: each.size, was: each.stock }));
    await products.takeStock(product.id, size, 1);
    await expect(products.save(input(product, seen))).rejects.toThrow(STOCK_CHANGED);
    expect(products.products().find((each) => each.id === product.id)!.sizes.find((each) => each.size === size)!.stock).toBe(stock - 1);
  });
});
