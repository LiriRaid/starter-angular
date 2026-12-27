import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { ProductsService, totalStock, type AdminProduct } from '@shared/products/products.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import { SessionService } from '@core/session/session.service';
import { formatPrice } from '@shared/utils/format-price';
import { SaButton, SaIcon, SaInput, SaMediaPreview, SaSelect, SaTable } from '@shared/components';
import { MediaDecisionDialog } from '@shared/media-library/media-decision-dialog';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { ProductEditor } from './product-editor';
import { StoreSale } from './store-sale';
import { AlertService } from '@shared/services/alert.service';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';
import { SaChip, STATE_COLORS } from '@shared/components/sa-chip/sa-chip';

/** Cada tipo de producto junto, por su nombre y sin tipo al final; dentro, se conserva el orden en que llegan (lo más nuevo primero). */
const byKind = (a: AdminProduct, b: AdminProduct): number => Number(!a.type) - Number(!b.type) || (a.type ?? '').localeCompare(b.type ?? '', 'es');

/** El catálogo de la tienda: la lista de productos con su precio, sus unidades y si se ven; se crean, editan y borran. */
@Component({
  selector: '__PREFIX__-products',
  imports: [SaChip, FormsModule, MediaDecisionDialog, ProductEditor, SaButton, SaIcon, SaInput, SaKpiGrid, SaMediaPreview, SaPageHero, SaSelect, SaTable, StoreSale, SaTooltip],
  templateUrl: './products.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Products {
  protected readonly state = STATE_COLORS;
  private readonly alerts = inject(AlertService);
  protected readonly session = inject(SessionService);
  protected readonly catalog = inject(ProductsService);

  readonly loading = signal(false);
  readonly error = signal('');
  readonly search = signal('');
  readonly editorOpen = signal(false);
  readonly editing = signal<AdminProduct | null>(null);
  /** El producto cuya foto se ve en grande. */
  protected readonly viewing = signal<AdminProduct | null>(null);
  protected readonly sizeNames = (product: AdminProduct): string => product.sizes.map((entry) => entry.size).join(' · ') || '—';
  /** El producto que se está vendiendo en persona. */
  protected readonly selling = signal<AdminProduct | null>(null);
  readonly pendingDelete = signal<AdminProduct | null>(null);
  readonly deleting = signal(false);

  protected readonly columns: SaTableColumn[] = [
    // El nombre no se corta aunque haya muchas columnas: si no caben, la tabla se desplaza. Lo que sobra se reparte entre las demás.
    { field: 'name', header: 'Producto', width: '22rem' },
    { field: 'category', header: 'Categoría', width: '11rem' },
    { field: 'price', header: 'Precio' },
    { field: 'size', header: 'Variante' },
    { field: 'stock', header: 'Unidades' },
    { field: 'published', header: 'Estado', width: '8rem' },
    { field: 'actions', header: 'Acciones', align: 'center', width: '12rem' },
  ];
  private readonly skeleton = inject(SkeletonRowsService);
  readonly stateFilter = signal<'' | 'visible' | 'hidden' | 'soldOut'>('');
  protected readonly stateOptions = [
    { id: 'all', name: 'Todos' },
    { id: 'visible', name: 'Visibles' },
    { id: 'hidden', name: 'Ocultos' },
    { id: 'soldOut', name: 'Agotados' },
  ];
  protected readonly rows = computed(() => {
    const text = this.search().trim().toLowerCase();
    const state = this.stateFilter();
    const category = this.categoryFilter();
    const type = this.typeFilter();
    const brand = this.brandFilter();
    return this.catalog
      .products()
      .filter(
        (product) =>
          (!category || product.categoryId === category) &&
          (!type || product.typeId === type) &&
          (!brand || product.brandId === brand) &&
          (!state || (state === 'soldOut' ? totalStock(product) === 0 : product.published === (state === 'visible'))) &&
          (!text || [product.name, product.brand, product.category, product.type].some((value) => value?.toLowerCase().includes(text))),
      )
      .sort(byKind);
  });
  protected readonly pendingRows = computed<AdminProduct[]>(() =>
    this.skeleton.pending('products', 'rows', { name: 'Nombre del producto', brand: 'Marca', category: 'Categoría', type: 'Tipo', price: 0, size: 'M', stock: 10, published: true, featured: false, photo: true }, 10).map(
      (row) => ({ id: row.id, name: row.name, brand: row.brand, category: row.category, type: row.type, price: row.price, images: row.photo ? [''] : [], published: row.published, featured: row.featured, sizes: row.size ? [{ size: row.size, stock: row.stock }] : [] }) as unknown as AdminProduct,
    ),
  );
  protected readonly kpis = computed<readonly SaKpi[]>(() => {
    const figures = this.loading() ? this.skeleton.figures('products', { total: 0, visible: 0, hidden: 0, units: 0, soldOut: 0, low: 0 }) : this.figures();
    return [
      { label: 'Productos', value: figures.total, meta: `${figures.visible} ${figures.visible === 1 ? 'visible' : 'visibles'}`, icon: 'Tag', live: true },
      { label: 'Ocultos', value: figures.hidden, meta: 'No salen en la tienda', icon: 'EyeOff' },
      { label: 'Unidades', value: figures.units, meta: 'En todas las variantes', icon: 'Images' },
      { label: 'Agotados', value: figures.soldOut, meta: `${figures.low} con pocas unidades`, icon: 'Info', live: true },
    ];
  });

  private figures() {
    const products = this.catalog.products();
    const stocks = products.map((product) => totalStock(product));
    const visible = products.filter((product) => product.published).length;
    return { total: products.length, visible, hidden: products.length - visible, units: stocks.reduce((total, stock) => total + stock, 0), soldOut: stocks.filter((stock) => stock === 0).length, low: stocks.filter((stock) => stock > 0 && stock <= 3).length };
  }

  readonly categoryFilter = signal('');
  readonly typeFilter = signal('');
  readonly brandFilter = signal('');
  protected readonly brandOptions = computed(() => this.optionsOf('brand', 'Todas'));
  protected readonly categoryOptions = computed(() => this.optionsOf('category', 'Todas'));
  protected readonly typeOptions = computed(() => this.optionsOf('type', 'Todos'));

  private optionsOf(kind: 'brand' | 'category' | 'type', all: string) {
    return [{ id: 'all', name: all }, ...this.catalog.options().filter((option) => option.kind === kind).map(({ id, name }) => ({ id, name }))];
  }

  protected chooseState(value: string): void {
    this.stateFilter.set(value === 'visible' || value === 'hidden' || value === 'soldOut' ? value : '');
  }
  protected readonly price = formatPrice;
  protected readonly stock = totalStock;

  constructor() {
    void this.load();
  }

  /** Tras una venta, las existencias se releen sin dibujar el skeleton encima. */
  protected async refreshStock(): Promise<void> {
    try {
      await this.catalog.load();
      // El diálogo de venta que siga abierto pasa a ver las existencias de ahora.
      this.selling.update((current) => current && (this.catalog.products().find((product) => product.id === current.id) ?? null));
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudieron cargar los productos.');
    }
  }

  async load(): Promise<void> {
    this.loading.set(true);
    this.error.set('');
    try {
      await this.catalog.load();
      // En el orden en que la tabla las muestra: así cada barra mide lo de su fila.
      this.skeleton.learn('products', { rows: [...this.catalog.products()].sort(byKind).map((product) => ({ name: product.name, brand: product.brand ?? '', category: product.category ?? '', type: product.type ?? '', price: product.price, featured: product.featured, size: product.sizes.map((entry) => entry.size).join(' · '), stock: totalStock(product), published: product.published, photo: product.images.length > 0 })), summary: [this.figures()] });
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudieron cargar los productos.');
    } finally {
      this.loading.set(false);
    }
  }

  open(product: AdminProduct | null = null): void {
    this.editing.set(product);
    this.editorOpen.set(true);
  }

  async remove(product: AdminProduct): Promise<void> {
    this.deleting.set(true);
    this.error.set('');
    try {
      await this.catalog.remove(product.id);
      this.pendingDelete.set(null);
      this.alerts.showSuccess('Producto eliminado', product.name);
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo eliminar.');
      this.alerts.showError('No se eliminó el producto', this.error());
    } finally {
      this.deleting.set(false);
    }
  }
}
