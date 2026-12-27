import { ChangeDetectionStrategy, Component, computed, effect, inject, input, model, signal, untracked } from '@angular/core';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { FormsModule } from '@angular/forms';

import { productFolder } from '@shared/media-library/media-folder';
import { AlertService } from '@shared/services/alert.service';
import { ProductsService, STOCK_CHANGED, type AdminProduct, type OptionKind, type ProductInput } from '@shared/products/products.service';
import { isTemporaryImage } from '@shared/utils/safe-image';
import { SaButton, SaIcon, SaInput, SaMediaPreview, SaModal, SaSelect, SaTextarea, SaToggle } from '@shared/components';
import { ImageField } from '@shared/media-library/image-field';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

const MAX_IMAGES = 8;
const MAX_SIZES = 20;

/** Los tres datos que filtran la tienda, cada uno con su lista. */
const OPTION_FIELDS: readonly { readonly kind: OptionKind; readonly label: string; readonly add: string }[] = [
  { kind: 'category', label: 'Categoría', add: 'Nueva categoría (Mujer, Hombre…)' },
  { kind: 'type', label: 'Tipo', add: 'Nuevo tipo (Blusa, Short…)' },
  { kind: 'brand', label: 'Marca', add: 'Nueva marca' },
];

interface SizeDraft {
  readonly size: string;
  readonly stock: string;
  /** El nombre y las unidades con que se abrió; una talla nueva no los tiene. */
  readonly from?: string;
  readonly was?: number;
}

/** El formulario de un producto: sus datos, sus variantes con unidades, sus fotos y si sale en la tienda. */
@Component({
  selector: '__PREFIX__-product-editor',
  imports: [SaNativeButton, FormsModule, ImageField, SaButton, SaIcon, SaInput, SaMediaPreview, SaModal, SaSelect, SaTextarea, SaToggle],
  templateUrl: './product-editor.html',
  // Cerrado no muestra nada: tampoco ocupa sitio (ni separación) en la página.
  host: { class: 'contents' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ProductEditor {
  protected readonly currency = CURRENCY_SYMBOL;
  private readonly catalog = inject(ProductsService);
  private readonly alerts = inject(AlertService);

  readonly visible = model(false);
  /** El producto que se edita; sin él, uno nuevo. */
  readonly product = input<AdminProduct | null>(null);

  protected readonly optionFields = OPTION_FIELDS;
  protected readonly maxImages = MAX_IMAGES;
  protected readonly maxSizes = MAX_SIZES;

  /** Las unidades de cada talla al abrir. */
  private opened = new Map<string, number>();
  readonly name = signal('');
  readonly price = signal('');
  readonly description = signal('');
  readonly selected = signal<Readonly<Record<OptionKind, string>>>({ brand: '', category: '', type: '' });
  readonly added = signal<Readonly<Record<OptionKind, string>>>({ brand: '', category: '', type: '' });
  readonly sizes = signal<readonly SizeDraft[]>([]);
  readonly images = signal<readonly string[]>([]);
  readonly published = signal(false);
  readonly featured = signal(false);
  readonly saving = signal(false);
  readonly error = signal('');
  /** La foto principal, abierta en grande. */
  protected readonly viewing = signal(false);
  protected readonly cover = computed(() => this.images().find((url) => url !== '') ?? '');

  protected readonly options = computed(() => {
    const all = this.catalog.options();
    const of = (kind: OptionKind) => [{ label: 'Sin elegir', value: '' }, ...all.filter((option) => option.kind === kind).map((option) => ({ label: option.name, value: option.id }))];
    return { brand: of('brand'), category: of('category'), type: of('type') };
  });

  /** Las fotos van a la carpeta del tipo elegido y, sin tipo, a la de la categoría: la misma que usa «Subir productos». */
  protected readonly folder = computed(() => {
    const { type, category } = this.selected();
    return productFolder(this.catalog.options().find((option) => option.id === (type || category))?.name);
  });

  constructor() {
    // Cada vez que se abre, el formulario empieza con lo guardado.
    effect(() => {
      if (!this.visible()) return;
      const product = this.product();
      untracked(() => this.fill(product));
    });
  }

  private fill(product: AdminProduct | null): void {
    this.name.set(product?.name ?? '');
    this.price.set(product ? String(product.price) : '');
    this.description.set(product?.description ?? '');
    this.selected.set({ brand: product?.brandId ?? '', category: product?.categoryId ?? '', type: product?.typeId ?? '' });
    this.added.set({ brand: '', category: '', type: '' });
    this.sizes.set(product?.sizes.map((entry) => ({ size: entry.size, stock: String(entry.stock), from: entry.size, was: entry.stock })) ?? [{ size: '', stock: '1' }]);
    this.images.set(product?.images.length ? product.images : ['']);
    this.published.set(product?.published ?? false);
    this.featured.set(product?.featured ?? false);
    this.error.set('');
    this.opened = new Map(product?.sizes.map((entry) => [entry.size, entry.stock]));
  }

  choose(kind: OptionKind, value: string): void {
    this.selected.update((current) => ({ ...current, [kind]: value }));
  }

  write(kind: OptionKind, value: string): void {
    this.added.update((current) => ({ ...current, [kind]: value }));
  }

  /** Crea la opción escrita y la deja elegida; una que ya existe se elige sin repetirla. */
  async addOption(kind: OptionKind): Promise<void> {
    const name = this.added()[kind].trim();
    if (!name) return;
    this.error.set('');
    try {
      const option = await this.catalog.addOption(kind, name);
      this.choose(kind, option.id);
      this.write(kind, '');
      this.alerts.showSuccess('Opción agregada', name);
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo agregar.');
      this.alerts.showError('No se agregó la opción', this.error());
    }
  }

  /** Borra la categoría, el tipo o la marca elegidos; si algún producto la tiene, se dice cuántas y no se toca. */
  async removeOption(kind: OptionKind): Promise<void> {
    const option = this.catalog.options().find((entry) => entry.id === this.selected()[kind]);
    const id = option?.id ?? this.selected()[kind];
    if (!id) return;
    this.error.set('');
    const used = this.catalog.products().filter((product) => ({ brand: product.brandId, category: product.categoryId, type: product.typeId })[kind] === id).length;
    if (used) {
      const what = { brand: 'la marca', category: 'la categoría', type: 'el tipo' }[kind];
      this.error.set(`«${option?.name}» la usa ${used} ${used === 1 ? 'producto' : 'productos'}: ${used === 1 ? 'cámbiale' : 'cámbiales'} ${what} antes de borrarla.`);
      this.alerts.showWarning('No se puede borrar', this.error());
      return;
    }
    try {
      await this.catalog.removeOption(id);
      this.choose(kind, '');
      this.alerts.showSuccess('Opción borrada', option?.name ?? '');
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo borrar.');
      this.alerts.showError('No se borró la opción', this.error());
    }
  }

  setSize(index: number, patch: Partial<SizeDraft>): void {
    this.sizes.update((sizes) => sizes.map((entry, position) => (position === index ? { ...entry, ...patch } : entry)));
  }

  addSize(): void {
    this.sizes.update((sizes) => [...sizes, { size: '', stock: '1' }]);
  }

  removeSize(index: number): void {
    this.sizes.update((sizes) => sizes.filter((_, position) => position !== index));
  }

  setImage(index: number, url: string): void {
    this.images.update((images) => images.map((image, position) => (position === index ? url : image)));
  }

  addImage(): void {
    this.images.update((images) => [...images, '']);
  }

  removeImage(index: number): void {
    this.images.update((images) => images.filter((_, position) => position !== index));
  }

  /** Lo que falta o está mal, o `null` si se puede guardar. */
  private problem(input: ProductInput): string | null {
    if (!input.name) return 'Escribe el nombre del producto.';
    if (this.price().trim() === '' || !Number.isFinite(input.price) || input.price < 0) return 'Escribe un precio válido.';
    if (input.sizes.some((entry) => !entry.size || !Number.isInteger(entry.stock) || entry.stock < 0)) return 'Cada variante necesita su nombre y unidades enteras.';
    if (new Set(input.sizes.map((entry) => entry.size.toLowerCase())).size !== input.sizes.length) return 'Hay una variante repetida.';
    if (input.images.some(isTemporaryImage)) return 'Hay una foto que todavía no se ha subido.';
    // Cada foto va con la variante de su mismo lugar: un hueco al guardar correría las siguientes a otra variante.
    const photos = this.images();
    const gap = photos.findIndex((url, at) => url === '' && photos.slice(at + 1).some(Boolean));
    if (input.sizes.length > 1 && gap >= 0 && input.sizes[gap]) return `Falta la foto de la variante ${input.sizes[gap]!.size}: las fotos van en el orden de las variantes.`;
    if (input.published && !input.sizes.length) return 'Para publicarlo agrega al menos una variante.';
    return null;
  }

  /** Lo que se veía de una talla. Una fila quitada y vuelta a escribir sigue siendo esa talla. */
  private seen(entry: SizeDraft): { readonly from?: string; readonly was?: number } {
    if (entry.from !== undefined) return { from: entry.from, was: entry.was };
    const size = entry.size.trim();
    const was = this.opened.get(size);
    return was === undefined || this.sizes().some((other) => other.from === size) ? {} : { from: size, was };
  }

  /** Las unidades se movieron: se releen y las tallas quedan con las de ahora; lo demás que se escribió se conserva. */
  private async takeStock(id: string): Promise<string> {
    try {
      await this.catalog.load();
    } catch {
      return `${STOCK_CHANGED} No se pudieron leer las de ahora: guarda otra vez en un momento.`;
    }
    const current = this.catalog.products().find((product) => product.id === id)?.sizes ?? [];
    const now = new Map(current.map((entry) => [entry.size, entry.stock]));
    const rows = () => current.map((entry) => ({ size: entry.size, stock: String(entry.stock), from: entry.size, was: entry.stock }));
    this.opened = new Map(now);
    // Si una talla ya no está (la quitaron o le cambiaron el nombre), las filas de antes no sirven para guardar.
    const gone = this.sizes().find((entry) => entry.from !== undefined && !now.has(entry.from));
    if (gone) {
      this.sizes.set(rows());
      return `${STOCK_CHANGED} La talla ${gone.from} ya no estaba: las tallas quedaron como están ahora. Revisa y guarda otra vez.`;
    }
    const changes: string[] = [];
    this.sizes.update((sizes) => sizes.map((entry) => {
      const from = entry.from ?? entry.size.trim();
      const stock = now.get(from);
      if (stock === undefined || stock === entry.was) return entry;
      changes.push(`Talla ${from}: quedan ${stock}.`);
      return { ...entry, from, stock: String(stock), was: stock };
    }));
    return [STOCK_CHANGED, ...changes, 'Revisa y guarda otra vez.'].join(' ');
  }

  async save(): Promise<void> {
    if (this.saving()) return;
    const id = this.product()?.id;
    const { brand, category, type } = this.selected();
    const input: ProductInput = {
      ...(id ? { id } : {}),
      name: this.name().trim(),
      price: Number(this.price()),
      description: this.description().trim(),
      brandId: brand || null,
      categoryId: category || null,
      typeId: type || null,
      // Solo se descarta la fila que nadie tocó; una con unidades y sin variante se señala.
      sizes: this.sizes()
        .filter((entry) => entry.size.trim() !== '' || !['', '1'].includes(entry.stock.trim()))
        .map((entry) => ({ size: entry.size.trim(), stock: entry.stock.trim() === '' ? Number.NaN : Number(entry.stock), ...this.seen(entry) })),
      images: this.images().filter((url) => url !== ''),
      published: this.published(),
      featured: this.featured(),
    };
    const problem = this.problem(input);
    if (problem) {
      this.error.set(problem);
      this.alerts.showWarning('Revisa el producto', problem);
      return;
    }
    this.saving.set(true);
    this.error.set('');
    try {
      await this.catalog.save(input);
      this.visible.set(false);
      this.alerts.showSuccess(id ? 'Producto guardado' : 'Producto creado', input.name);
    } catch (failure) {
      const message = failure instanceof Error ? failure.message : 'No se pudo guardar.';
      this.error.set(message === STOCK_CHANGED && id ? await this.takeStock(id) : message);
      this.alerts.showError('No se guardó el producto', this.error());
    } finally {
      this.saving.set(false);
    }
  }
}
