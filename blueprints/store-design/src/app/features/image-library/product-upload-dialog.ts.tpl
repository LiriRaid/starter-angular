import { ChangeDetectionStrategy, Component, computed, effect, inject, model, output, signal, untracked, type WritableSignal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { productFolder } from '@shared/media-library/media-folder';
import { MEDIA_LIBRARY } from '@shared/media-library/media-library';
import { MEDIA_UPLOADER } from '@shared/media-library/media-uploader';
import { IMAGE_TYPES, prepareImage } from '@shared/media-library/prepare-image';
import { ProductsService, type OptionKind } from '@shared/products/products.service';
import { safeImage } from '@shared/store-design/store-design';
import { SaButton, SaInput, SaModal, SaSelect, SaToggle } from '@shared/components';
import { FilePreviews, addFiles } from './file-previews';
import { UploadProgress } from './upload-progress';
import { AlertService } from '@shared/services/alert.service';

/** La foto elegida es la de otro producto: no se crea una segunda con ella. */
class PhotoOfAnother extends Error {}

/** El nombre de un archivo sin su extensión, para nombrar el producto. */
const baseName = (file: File): string => file.name.replace(/\.[^.]+$/, '').replace(/[-_]+/g, ' ').trim().slice(0, 120);

/** Lo que cada foto puede decir por su cuenta; lo que no dice lo toma de lo común. */
interface Entry {
  readonly name: string;
  readonly type: string;
  readonly brand: string;
  readonly price: string;
  readonly size: string;
  readonly units: string;
}

/**
 * «Subir productos»: una o varias fotos, que se suman al elegirlas y se quitan de una en una. Cada foto crea su producto y se
 * guarda en la carpeta de su tipo (o de su categoría) en `product-images`. El nombre sale del archivo y se puede cambiar. Con
 * varias, la categoría, el tipo, la marca, el precio, la variante y las unidades de arriba valen para todas, y cada ficha puede
 * decir los suyos.
 * Sin variante el producto se crea sin existencias y oculto, para completarlo al editarlo.
 */
@Component({
  selector: '__PREFIX__-product-upload-dialog',
  imports: [FilePreviews, FormsModule, SaButton, SaInput, SaModal, SaSelect, SaToggle, UploadProgress],
  template: `
    <sa-modal [(visible)]="visible" title="Subir productos" [width]="several() ? 'min(94vw, 46rem)' : 'min(94vw, 34rem)'" [closable]="!progress()" [draggable]="false" [resizable]="false" showFooter>
      @if (visible()) {
        <form id="product-upload-form" class="flex min-w-0 flex-col gap-4" (submit)="$event.preventDefault(); save()">
          <!-- Subiendo no se toca nada. -->
          <fieldset class="contents" [disabled]="!!progress()">
          <div class="flex flex-wrap items-center gap-3">
            <sa-button size="small" variant="outlined" icon="Upload" label="Elegir fotos" [disabled]="!!progress()" (onClick)="picker.click()" />
            <span class="text-caption-1-regular text-(--app-text-muted)" data-picked>{{ files().length ? files().length + (files().length === 1 ? ' foto elegida' : ' fotos elegidas') : 'Ninguna foto elegida' }}</span>
            <input #picker type="file" class="hidden" multiple [accept]="accept" aria-label="Elegir fotos de productos" (change)="pick($event)" />
          </div>
          @if (!several()) {
            <__PREFIX__-file-previews [files]="files()" removable (removed)="remove($event)" />
            <sa-input inputId="upload-name" label="Nombre del producto" variant="on" [value]="singleName()" (valueChange)="writeName($event)" />
          } @else {
            <h3 class="text-caption-1-bold text-(--app-text-color)">Para todas las fotos</h3>
          }
          <sa-select inputId="upload-category" label="Categoría" variant="on" [options]="categories()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="category()" (ngModelChange)="category.set($event)" [ngModelOptions]="{ standalone: true }" />
          <div class="flex items-center gap-2">
            <sa-input class="min-w-0 flex-1" inputId="upload-new-category" label="Nueva categoría (Mujer, Hombre…)" variant="on" [value]="newCategory()" (valueChange)="newCategory.set($event)" (keydown.enter)="$event.preventDefault(); addCategory()" />
            <sa-button size="small" variant="outlined" icon="Plus" ariaLabel="Agregar categoría" [disabled]="!newCategory().trim()" (onClick)="addCategory()" />
          </div>
          <sa-select inputId="upload-type" label="Tipo (carpeta donde se guarda)" variant="on" [options]="types()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="type()" (ngModelChange)="type.set($event)" [ngModelOptions]="{ standalone: true }" />
          <div class="flex items-center gap-2">
            <sa-input class="min-w-0 flex-1" inputId="upload-new-type" label="Nuevo tipo (Tazas, Mochilas…)" variant="on" [value]="newType()" (valueChange)="newType.set($event)" (keydown.enter)="$event.preventDefault(); addType()" />
            <sa-button size="small" variant="outlined" icon="Plus" ariaLabel="Agregar tipo" [disabled]="!newType().trim()" (onClick)="addType()" />
          </div>
          <sa-select inputId="upload-brand" label="Marca (opcional)" variant="on" [options]="brands()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="brand()" (ngModelChange)="brand.set($event)" [ngModelOptions]="{ standalone: true }" />
          <div class="flex items-center gap-2">
            <sa-input class="min-w-0 flex-1" inputId="upload-new-brand" label="Nueva marca" variant="on" [value]="newBrand()" (valueChange)="newBrand.set($event)" (keydown.enter)="$event.preventDefault(); addBrand()" />
            <sa-button size="small" variant="outlined" icon="Plus" ariaLabel="Agregar marca" [disabled]="!newBrand().trim()" (onClick)="addBrand()" />
          </div>
          <div class="grid gap-3 sm:grid-cols-3">
            <sa-input inputId="upload-price" label="Precio (L)" type="number" variant="on" [value]="price()" (valueChange)="price.set($event)" />
            <sa-input inputId="upload-size" label="Variante (opcional)" variant="on" [value]="size()" (valueChange)="size.set($event)" />
            <sa-input inputId="upload-units" label="Unidades" type="number" variant="on" [readonlyInput]="!size().trim()" [value]="size().trim() ? units() : '0'" (valueChange)="units.set($event)" />
          </div>
          @if (!size().trim()) {
            <p class="text-caption-1-regular text-(--app-text-muted)" data-no-size>Sin variante se crea sin unidades y oculto; agrégalas al editarlo.</p>
          }
          <label class="flex items-center gap-3 text-caption-1-regular text-(--app-text-color)">
            Visible en la tienda
            <sa-toggle [checked]="published()" ariaLabel="Visible en la tienda" (changed)="published.set($event)" />
          </label>
          @if (several()) {
            <h3 class="text-caption-1-bold text-(--app-text-color)">Cada foto</h3>
            <__PREFIX__-file-previews [files]="files()" removable (removed)="remove($event)">
              <ng-template let-file let-index="index">
                <div class="grid min-w-0 gap-3 sm:grid-cols-6">
                  <sa-input class="sm:col-span-6" [inputId]="'upload-name-' + index" label="Nombre" variant="on" [value]="entry(file).name" (valueChange)="write(file, 'name', $event)" />
                  <sa-select class="sm:col-span-3" [inputId]="'upload-type-' + index" label="Tipo" variant="on" [options]="types()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="entry(file).type" (ngModelChange)="write(file, 'type', $event)" [ngModelOptions]="{ standalone: true }" />
                  <sa-select class="sm:col-span-3" [inputId]="'upload-brand-' + index" label="Marca" variant="on" [options]="brands()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="entry(file).brand" (ngModelChange)="write(file, 'brand', $event)" [ngModelOptions]="{ standalone: true }" />
                  <sa-input class="sm:col-span-2" [inputId]="'upload-price-' + index" label="Precio (L)" type="number" variant="on" [value]="entry(file).price" (valueChange)="write(file, 'price', $event)" />
                  <sa-input class="sm:col-span-2" [inputId]="'upload-size-' + index" label="Variante" variant="on" [value]="entry(file).size" (valueChange)="write(file, 'size', $event)" />
                  <sa-input class="sm:col-span-2" [inputId]="'upload-units-' + index" label="Unidades" type="number" variant="on" [readonlyInput]="!entry(file).size.trim()" [value]="entry(file).size.trim() ? entry(file).units : '0'" (valueChange)="write(file, 'units', $event)" />
                </div>
              </ng-template>
            </__PREFIX__-file-previews>
          }
          </fieldset>
          @if (progress(); as current) {
            <__PREFIX__-upload-progress [done]="current.done" [total]="current.total" [step]="current.step" />
          }
          @if (error()) {
            <p class="text-caption-1-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
          }
        </form>
      }
      <div modal-footer class="flex flex-wrap justify-end gap-2">
        <sa-button size="small" variant="outlined" icon="X" label="Cancelar" [disabled]="!!progress()" (onClick)="visible.set(false)" />
        <sa-button size="small" type="submit" form="product-upload-form" icon="Upload" label="Subir" [loading]="!!progress()" />
      </div>
    </sa-modal>
  `,
  // Cerrado no muestra nada: tampoco ocupa sitio (ni separación) en la página.
  host: { class: 'contents' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ProductUploadDialog {
  private readonly catalog = inject(ProductsService);
  private readonly uploader = inject(MEDIA_UPLOADER);
  private readonly library = inject(MEDIA_LIBRARY);
  private readonly alerts = inject(AlertService);

  readonly visible = model(false);
  /** Terminó de subir al menos un producto. */
  readonly saved = output<void>();

  protected readonly accept = IMAGE_TYPES.join(',');
  readonly files = signal<readonly File[]>([]);
  /** Lo que cada foto dice por su cuenta. */
  private readonly drafts = signal<ReadonlyMap<File, Partial<Entry>>>(new Map());
  /** El nombre escrito antes de elegir ninguna foto: es el de la primera. */
  private readonly typed = signal('');
  readonly several = computed(() => this.files().length > 1);
  readonly category = signal('');
  readonly newCategory = signal('');
  readonly type = signal('');
  readonly newType = signal('');
  readonly brand = signal('');
  readonly newBrand = signal('');
  readonly price = signal('');
  readonly size = signal('Única');
  readonly units = signal('1');
  readonly published = signal(false);
  /** `step` es lo que va del archivo en curso: preparado, subido y con su producto creado. */
  readonly progress = signal<{ readonly done: number; readonly total: number; readonly step: number } | null>(null);
  readonly error = signal('');

  protected readonly categories = computed(() => [
    { label: 'Elige una categoría', value: '' },
    ...this.catalog.options().filter((option) => option.kind === 'category').map((option) => ({ label: option.name, value: option.id })),
  ]);
  protected readonly types = computed(() => [
    { label: 'Sin elegir', value: '' },
    ...this.catalog.options().filter((option) => option.kind === 'type').map((option) => ({ label: option.name, value: option.id })),
  ]);
  protected readonly brands = computed(() => [
    { label: 'Sin marca', value: '' },
    ...this.catalog.options().filter((option) => option.kind === 'brand').map((option) => ({ label: option.name, value: option.id })),
  ]);

  constructor() {
    effect(() => {
      if (!this.visible()) return;
      untracked(() => {
        this.files.set([]);
        this.drafts.set(new Map());
        this.typed.set('');
        this.category.set('');
        this.newCategory.set('');
        this.type.set('');
        this.newType.set('');
        this.brand.set('');
        this.newBrand.set('');
        this.price.set('');
        this.size.set('Única');
        this.units.set('1');
        this.published.set(false);
        this.error.set('');
        if (!this.catalog.loaded()) void this.catalog.load().catch(() => this.error.set('No se pudieron cargar las categorías.'));
      });
    });
  }

  pick(event: Event): void {
    const input = event.target as HTMLInputElement;
    const first = !this.files().length;
    this.files.set(addFiles(this.files(), Array.from(input.files ?? [])));
    input.value = '';
    this.error.set('');
    if (first && this.files().length && this.typed().trim()) {
      this.write(this.files()[0]!, 'name', this.typed());
      this.typed.set('');
    }
  }

  remove(file: File): void {
    if (this.progress()) return;
    const left = this.files().filter((other) => other !== file);
    this.files.set(left);
    this.drafts.update((drafts) => new Map([...drafts].filter(([other]) => other !== file)));
    if (left.length === 1) this.fold(left[0]!);
  }

  /** Con una sola foto solo se ven los campos comunes: lo que ella decía por su cuenta pasa a ellos. */
  private fold(file: File): void {
    const { name, type, brand, price, size, units } = this.drafts().get(file) ?? {};
    for (const [field, value] of [[this.type, type], [this.brand, brand], [this.price, price], [this.size, size], [this.units, units]] as const) {
      if (value !== undefined) field.set(value);
    }
    this.drafts.set(new Map(name === undefined ? [] : [[file, { name }]]));
  }

  /** Lo que se va a crear con esa foto. */
  entry(file: File): Entry {
    return { name: baseName(file), type: this.type(), brand: this.brand(), price: this.price(), size: this.size(), units: this.units(), ...this.drafts().get(file) };
  }

  write(file: File, key: keyof Entry, value: string): void {
    if (this.progress()) return;
    this.drafts.update((drafts) => new Map(drafts).set(file, { ...drafts.get(file), [key]: value }));
  }

  protected singleName(): string {
    const file = this.files()[0];
    return file ? this.entry(file).name : this.typed();
  }

  writeName(value: string): void {
    const file = this.files()[0];
    if (file) this.write(file, 'name', value);
    else this.typed.set(value);
  }

  addCategory(): Promise<void> {
    return this.add('category', this.newCategory, this.category, 'Categoría agregada', 'la categoría');
  }

  addType(): Promise<void> {
    return this.add('type', this.newType, this.type, 'Tipo agregado', 'el tipo');
  }

  addBrand(): Promise<void> {
    return this.add('brand', this.newBrand, this.brand, 'Marca agregada', 'la marca');
  }

  /** Crea la opción escrita y la deja elegida. */
  private async add(kind: OptionKind, written: WritableSignal<string>, chosen: WritableSignal<string>, done: string, what: string): Promise<void> {
    if (!written().trim()) return;
    try {
      const option = await this.catalog.addOption(kind, written());
      chosen.set(option.id);
      written.set('');
      this.alerts.showSuccess(done, option.name);
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : `No se pudo agregar ${what}.`);
      this.alerts.showError(`No se agregó ${what}`, this.error());
    }
  }

  private announce(created: number, failed: number): void {
    const products = `${created} ${created === 1 ? 'producto creado' : 'productos creados'}`;
    if (!failed) this.alerts.showSuccess('Subida completa', products);
    else if (created) this.alerts.showWarning('Subida incompleta', `${products}; ${failed} sin subir.`);
    else this.alerts.showError('No se subió nada', 'Las fotos siguen elegidas para reintentar.');
  }

  private problem(): string {
    if (!this.files().length) return 'Elige al menos una foto.';
    if (!this.category()) return 'Elige la categoría.';
    for (const file of this.files()) {
      const problem = this.wrong(this.entry(file));
      if (problem) return this.several() ? `«${this.entry(file).name || file.name}»: ${problem}` : problem;
    }
    return '';
  }

  private wrong({ price, size, units }: Entry): string {
    if (price.trim() === '' || !(Number(price) >= 0)) return 'Escribe un precio válido.';
    if (!size.trim()) return this.published() ? 'Para dejarlo visible en la tienda escribe la variante.' : '';
    if (!Number.isInteger(Number(units)) || Number(units) < 0) return 'Escribe las unidades enteras.';
    return '';
  }

  /**
   * La foto en la carpeta que le toca y con el nombre del producto. Si la misma foto ya estaba guardada: la de otro producto
   * no se repite; una que nadie usa se guarda como nueva, para que aparezca donde se la espera; y la que el sitio usa se
   * queda donde está.
   */
  private async store(file: File, name: string, folder: string, taken: ReadonlyMap<string, string>, step: (fraction: number) => void): Promise<string> {
    const prepared = await prepareImage(file);
    step(0.35);
    const target = { bucket: 'product-images' as const, folder };
    const named = (title: string) => new File([prepared], `${title}.${prepared.type.split('/')[1]}`, { type: prepared.type });
    let result = await this.uploader.upload(named(name), target);
    if (result.status === 'exists') {
      const url = result.asset.url;
      // La de otro producto: una ya creada, o una de este mismo lote, que la lista todavía no trae.
      const owner = taken.get(url) ?? this.catalog.products().find((product) => product.images.includes(url))?.name;
      if (owner !== undefined) throw new PhotoOfAnother(`«${name}»: esa foto ya la usa «${owner}», así que no se creó otro producto.`);
      const removed = await this.library.remove(result.asset.id).then(
        () => true,
        // Una sección de la tienda la usa: se comparte la que hay.
        () => false,
      );
      // Ya borrada, si no vuelve a subir el producto no se crea: apuntaría a una foto que no está.
      if (removed) result = await this.uploader.upload(named(name), target);
    }
    // Otra foto distinta con el mismo nombre: se guarda con otro.
    if (result.status === 'name_conflict') result = await this.uploader.upload(named(`${name} ${Date.now()}`), target);
    step(0.7);
    const url = safeImage(result.asset.url);
    if (!url || result.status === 'name_conflict') throw new Error('No se pudo guardar la foto.');
    return url;
  }

  async save(): Promise<void> {
    if (this.progress()) return;
    const problem = this.problem();
    if (problem) {
      this.error.set(problem);
      this.alerts.showWarning('Falta un dato', problem);
      return;
    }
    const files = this.files();
    const categoryId = this.category();
    const failed: File[] = [];
    const reasons: string[] = [];
    /** Las fotos que ya se llevó un producto de este lote, con su nombre. */
    const taken = new Map<string, string>();
    // Lo que se va a crear queda fijado aquí: lo que se toque mientras sube no lo cambia.
    const entries = new Map(files.map((file) => [file, this.entry(file)]));
    const published = this.published();
    this.error.set('');
    this.progress.set({ done: 0, total: files.length, step: 0 });
    for (const [index, file] of files.entries()) {
      try {
        const entry = entries.get(file)!;
        const typeId = entry.type || null;
        const folder = productFolder(this.catalog.options().find((option) => option.id === (typeId ?? categoryId))?.name);
        const name = (entry.name.trim() || baseName(file) || `Producto ${index + 1}`).slice(0, 120);
        const image = await this.store(file, name, folder, taken, (step) => this.progress.set({ done: index, total: files.length, step }));
        await this.catalog.create({
          name,
          description: '',
          price: Number(entry.price),
          brandId: entry.brand || null,
          categoryId,
          typeId,
          sizes: entry.size.trim() ? [{ size: entry.size.trim(), stock: Number(entry.units) }] : [],
          images: [image],
          published,
          featured: false,
        });
        taken.set(image, name);
      } catch (failure) {
        failed.push(file);
        if (failure instanceof PhotoOfAnother) reasons.push(failure.message);
      }
      this.progress.set({ done: index + 1, total: files.length, step: 0 });
    }
    // La barra se queda en 100 % mientras se vuelve a leer la lista.
    await this.catalog.load().catch(() => undefined);
    this.progress.set(null);
    this.announce(files.length - failed.length, failed.length);
    if (failed.length < files.length) this.saved.emit();
    if (failed.length) {
      // Quedan elegidas las que fallaron, para reintentar solo esas.
      this.files.set(failed);
      if (failed.length === 1) this.fold(failed[0]!);
      this.error.set(reasons.length ? reasons.join(' ') : `No se pudieron subir ${failed.length}: ${failed.map((file) => file.name).join(', ')}`);
    } else this.visible.set(false);
  }
}
