import { Injectable } from '@angular/core';

import { sampleImage } from '@shared/data/sample-image';
import { ago, clone, sampleDelay, sampleId } from '@shared/data/sample-delay';
import { ProductsService, STOCK_CHANGED, type AdminProduct, type OptionKind, type ProductInput, type ProductList, type ProductOption } from './products.service';

const OPTIONS: ProductOption[] = [
  { id: 'b-norte', kind: 'brand', name: 'Norte' },
  { id: 'b-alba', kind: 'brand', name: 'Alba' },
  { id: 'b-roble', kind: 'brand', name: 'Roble' },
  { id: 'c-hogar', kind: 'category', name: 'Hogar' },
  { id: 'c-tecnologia', kind: 'category', name: 'Tecnología' },
  { id: 'c-accesorios', kind: 'category', name: 'Accesorios' },
  { id: 't-nuevo', kind: 'type', name: 'Nuevo' },
  { id: 't-oferta', kind: 'type', name: 'Oferta' },
];

const SEED: readonly [string, number, string, string, string, readonly (readonly [string, number])[], boolean][] = [
  ['Taza de cerámica', 12, 'b-alba', 'c-hogar', 't-nuevo', [['Única', 24]], true],
  ['Lámpara de escritorio', 45, 'b-roble', 'c-hogar', 't-oferta', [['Blanca', 6], ['Negra', 3]], true],
  ['Auriculares inalámbricos', 79, 'b-norte', 'c-tecnologia', 't-nuevo', [['Única', 9]], true],
  ['Mochila urbana', 54, 'b-norte', 'c-accesorios', 't-nuevo', [['20 L', 5], ['30 L', 0]], true],
  ['Botella térmica', 22, 'b-alba', 'c-accesorios', 't-oferta', [['500 ml', 18], ['750 ml', 11]], true],
  ['Cargador rápido', 29, 'b-norte', 'c-tecnologia', 't-oferta', [['Única', 0]], true],
  ['Cojín de lino', 31, 'b-roble', 'c-hogar', 't-nuevo', [['Arena', 7], ['Gris', 4]], false],
  ['Libreta de tapa dura', 9, 'b-alba', 'c-accesorios', 't-nuevo', [['A5', 30]], true],
];

const sample = (): AdminProduct[] =>
  SEED.map(([name, price, brandId, categoryId, typeId, sizes, published], index) => ({
    id: `p-${index + 1}`,
    slug: name.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9]+/g, '-'),
    name,
    description: `${name} de ejemplo. Cambia este texto por la descripción real del producto.`,
    price,
    brandId,
    categoryId,
    typeId,
    brand: OPTIONS.find((option) => option.id === brandId)?.name ?? null,
    category: OPTIONS.find((option) => option.id === categoryId)?.name ?? null,
    type: OPTIONS.find((option) => option.id === typeId)?.name ?? null,
    images: [sampleImage(index * 45, name)],
    featured: index < 3,
    likes: 40 - index * 4,
    createdAt: ago(index * 1440),
    sizes: sizes.map(([size, stock]) => ({ size, stock })),
    published,
  }));

/**
 * El catálogo de ejemplo, en memoria: crear, editar, borrar y las opciones funcionan y se ven en todo el panel (y en la
 * vista previa de la tienda) hasta recargar. Reemplázalo por `HttpProductsService` cuando tengas tu API.
 */
@Injectable()
export class InMemoryProductsService extends ProductsService {
  private items = sample();
  private choices = [...OPTIONS];

  /** Descuenta unidades de una variante; lo usa la venta en tienda de ejemplo. Falla si no alcanzan. */
  async takeStock(productId: string, size: string, quantity: number): Promise<AdminProduct> {
    const product = this.items.find((item) => item.id === productId);
    const entry = product?.sizes.find((each) => each.size === size);
    if (!product || !entry || entry.stock < quantity) throw new Error('Ya no quedan esas unidades. Actualiza y revisa las existencias.');
    const changed = { ...product, sizes: product.sizes.map((each) => (each.size === size ? { ...each, stock: each.stock - quantity } : each)) };
    this.items = this.items.map((item) => (item.id === productId ? changed : item));
    await this.refresh();
    return changed;
  }

  protected override async fetchList(): Promise<ProductList> {
    await sampleDelay();
    return clone({ products: this.items, options: this.choices });
  }

  protected override async put(input: ProductInput): Promise<void> {
    await sampleDelay(200);
    const name = (kind: OptionKind, id: string | null) => this.choices.find((option) => option.kind === kind && option.id === id)?.name ?? null;
    const current = input.id ? this.items.find((item) => item.id === input.id) : undefined;
    // Como el servidor: si las unidades se movieron mientras se editaba (una venta), no se pisan.
    const sold = current && input.sizes.some(({ from, was }) => from !== undefined && current.sizes.find((size) => size.size === from)?.stock !== was);
    if (sold) throw new Error(STOCK_CHANGED);
    const product: AdminProduct = {
      likes: 0,
      createdAt: new Date().toISOString(),
      ...current,
      ...input,
      sizes: input.sizes.map(({ size, stock }) => ({ size, stock })),
      id: current?.id ?? sampleId('p'),
      brand: name('brand', input.brandId),
      category: name('category', input.categoryId),
      type: name('type', input.typeId),
    };
    this.items = current ? this.items.map((item) => (item.id === product.id ? product : item)) : [product, ...this.items];
  }

  protected override async delete(id: string): Promise<void> {
    await sampleDelay(200);
    this.items = this.items.filter((item) => item.id !== id);
  }

  protected override async putOption(kind: OptionKind, name: string): Promise<ProductOption> {
    await sampleDelay(150);
    if (this.choices.some((option) => option.kind === kind && option.name.toLowerCase() === name.toLowerCase())) throw new Error('Ya existe una opción con ese nombre.');
    const option = { id: sampleId(kind[0]!), kind, name };
    this.choices = [...this.choices, option];
    return option;
  }

  protected override async deleteOption(id: string): Promise<void> {
    await sampleDelay(150);
    this.choices = this.choices.filter((option) => option.id !== id);
  }
}
