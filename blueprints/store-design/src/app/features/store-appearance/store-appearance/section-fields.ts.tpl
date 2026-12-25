import { ChangeDetectionStrategy, Component, computed, inject, input, signal } from '@angular/core';
import { mediaFolderFor } from '@shared/store-design/media-folders';
import { FormsModule } from '@angular/forms';

import {
  SIZE_ROLES,
  isTemporaryImage,
  sectionSize,
  sectionType,
  type ItemsField,
  type SectionItem,
  type SettingValue,
  type SizeRole,
  type StoreSection,
} from '@shared/store-design/store-design';
import { StoreDesignService, type SpaceSide } from '@shared/store-design/store-design.service';
import { shownProducts } from '@shared/store-sections/section-content';
import { STORE_PRODUCTS, type StoreProduct } from '@shared/store-sections/store-products';
import { MIN_INTENSITY, type SectionColorRole } from '@shared/store-design/store-theme';
import { SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle } from '@shared/components';
import { ImageField } from '@shared/media-library/image-field';
import { ImageTile, TEMPORARY_IMAGE_NOTICE } from '@shared/media-library/image-tile';
import { IntensitySlider } from './intensity-slider';
import { LinkField } from './link-field';
import { SectionItemsEditor } from './section-items-editor';
import { StoreColorSelect } from './store-color-select';
import { StoreProductsEditor } from './store-products-editor';

const isSpaceSide = (key: string): key is SpaceSide => key === 'spaceTop' || key === 'spaceBottom';

/**
 * El formulario de una sección: un control por campo de su tipo. Cada cambio pasa por el contrato y se ve al instante en
 * la vista previa. Una lista (diapositivas, imágenes) se resume aquí: cada elemento con su miniatura y, al otro lado, el
 * botón para cambiar su foto. Entera se edita en su modal, donde se reordena. Al final, los
 * tamaños de sus títulos, textos y botones (los tokens de tipografía y los tamaños de `sa-button`) y los colores de la
 * sección, si no lleva los de la tienda.
 */
@Component({
  selector: '__PREFIX__-section-fields',
  imports: [
    FormsModule,
    ImageField,
    ImageTile,
    IntensitySlider,
    LinkField,
    SaButton,
    SaIcon,
    SaInput,
    SaSelect,
    SaTextarea,
    SaToggle,
    SectionItemsEditor,
    StoreColorSelect,
    StoreProductsEditor,
  ],
  templateUrl: './section-fields.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SectionFields {
  protected readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  /** La carpeta de `site-images` de las imágenes de esta sección: la de su página, el logo o las colecciones. */
  protected readonly mediaFolder = computed(() => mediaFolderFor(this.section(), this.design.pages()));
  /** Los campos de su tipo que aplican ahora: uno con `showWhen` espera a que el otro ajuste tenga ese valor. */
  readonly fields = computed(() => {
    const { type, settings } = this.section();
    return (sectionType(type)?.fields ?? []).filter((field) => field.kind !== 'toggle' || !field.showWhen || settings[field.showWhen.key] === field.showWhen.equals);
  });
  /** Dos selects por rol con tamaño de su tipo: el de escritorio, con el elegido o el de fábrica, y el de móvil, automático si no se elige. */
  readonly sizes = computed(() => {
    const section = this.section();
    return (Object.keys(sectionType(section.type)?.sizes ?? {}) as SizeRole[]).map((role) => ({
      role,
      ...SIZE_ROLES[role],
      value: sectionSize(section, role),
      mobile: section.mobileSizes?.[role] ?? '',
      mobileOptions: [{ label: 'Automático', value: '' }, ...SIZE_ROLES[role].options],
    }));
  });
  /** La lista cuyo modal está abierto, por su clave. */
  readonly editing = signal<string | null>(null);
  /** Las fotos de las listas que se están subiendo: mientras haya una, el modal que las reordena no se abre. */
  readonly uploads = signal(0);
  /** Por qué no se pudo subir la última foto de cada lista, por su clave. */
  readonly itemErrors = signal<Readonly<Record<string, string>>>({});
  protected readonly notice = TEMPORARY_IMAGE_NOTICE;

  text(key: string): string {
    const value = this.section().settings[key];
    return typeof value === 'string' || typeof value === 'number' ? String(value) : '';
  }

  flag(key: string): boolean {
    return isSpaceSide(key) ? this.design.spaced(this.section().id, key) : this.section().settings[key] === true;
  }

  items(key: string): readonly SectionItem[] {
    const value = this.section().settings[key];
    return Array.isArray(value) ? value : [];
  }

  private readonly catalog = inject(STORE_PRODUCTS, { optional: true });

  /** Los productos publicadas que dibuja la sección; `null` sin catálogo. */
  shown(): readonly StoreProduct[] | null {
    const catalog = this.catalog?.();
    return catalog ? shownProducts(catalog, this.section()) : null;
  }

  productCount(): number {
    const limit = this.section().settings['limit'];
    return this.shown()?.length ?? (typeof limit === 'number' ? limit : 0);
  }

  /** Los colores propios de la sección, cada uno con el lugar donde se aplica. */
  protected readonly colorRoles = computed(() => [
    { role: 'primary' as const, label: 'Principal', place: 'primary' as const },
    { role: 'background' as const, label: 'Fondo', place: this.section().type === 'header' ? ('header' as const) : ('sections' as const) },
    { role: 'text' as const, label: 'Texto', place: 'text' as const },
    { role: 'border' as const, label: 'Borde', place: 'border' as const },
  ]);
  protected readonly minIntensity = MIN_INTENSITY;

  /** Cuánto se ve el color de la sección, en %; sin ajuste, el original. */
  intensity(role: SectionColorRole): number {
    return this.section().colors?.intensity?.[role] ?? 100;
  }

  /** El color de esa parte se aplica de verdad (es de su grupo y no es de la paleta antigua del backoffice): solo entonces tiene sentido ajustarlo. */
  intensityApplies(role: SectionColorRole): boolean {
    const ref = this.section().colors?.[role];
    return !!ref && ref.startsWith(role === 'text' || role === 'primary' ? 'primary:' : 'surface:');
  }

  setIntensity(role: SectionColorRole, percent: number): void {
    this.design.setSectionIntensity(this.section().id, role, percent);
  }

  inputId(key: string): string {
    return `section-${this.section().id}-${key}`;
  }

  set(key: string, value: SettingValue): void {
    if (isSpaceSide(key)) this.design.setSpace(this.section().id, key, value === true);
    else this.design.update(this.section().id, { [key]: value });
  }

  setNumber(key: string, value: string): void {
    const number = Number(value);
    if (value !== '' && Number.isFinite(number)) this.set(key, number);
  }

  /** Lo que se lee de un elemento en el resumen: su primer texto, o su nombre y su número. */
  itemSummary(field: ItemsField, item: SectionItem, index: number): string {
    const text = field.fields.find(
      (itemField) => itemField.kind === 'text' && item[itemField.key]?.trim(),
    );
    return text ? (item[text.key] ?? '').trim() : `${field.itemLabel} ${index + 1}`;
  }

  /** La clave de la imagen de los elementos de una lista, si la tienen. */
  imageKey(field: ItemsField): string | undefined {
    return field.fields.find((itemField) => itemField.kind === 'image')?.key;
  }

  hasTemporaryImage(field: ItemsField): boolean {
    const key = this.imageKey(field);
    return key !== undefined && this.items(field.key).some((item) => isTemporaryImage(item[key]));
  }

  /** Cambia un dato de un elemento sobre el borrador de ahora: dos fotos que terminan seguidas no se pisan. */
  setItem(listKey: string, index: number, key: string, value: string): void {
    const list = this.design.sections().find((section) => section.id === this.section().id)
      ?.settings[listKey];
    if (!Array.isArray(list)) return;
    this.set(
      listKey,
      (list as readonly SectionItem[]).map((item, position) =>
        position === index ? { ...item, [key]: value } : item,
      ),
    );
  }

  onUploading(uploading: boolean): void {
    this.uploads.update((count) => count + (uploading ? 1 : -1));
  }

  setItemError(listKey: string, error: string): void {
    this.itemErrors.update((errors) => ({ ...errors, [listKey]: error }));
  }
}
