import { ChangeDetectionStrategy, Component, computed, inject, input, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { SIZE_ROLES, isTemporaryImage, sectionSize, sectionType, type ItemsField, type SectionItem, type SettingValue, type SizeRole, type StoreSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle } from '@shared/components';
import { ImageField } from './image-field';
import { ImageTile, TEMPORARY_IMAGE_NOTICE } from './image-tile';
import { SectionItemsEditor } from './section-items-editor';
import { StoreColorSelect } from './store-color-select';
import { StoreProductsEditor } from './store-products-editor';

/**
 * El formulario de una sección: un control por campo de su tipo. Cada cambio pasa por el contrato y se ve al instante en
 * la vista previa. Una lista (diapositivas, imágenes) se resume aquí: cada elemento con su miniatura y, al otro lado, el
 * botón para cambiar su foto. Entera se edita en su modal, donde se reordena. Al final, los
 * tamaños de sus títulos, textos y botones (los tokens de tipografía y los tamaños de `sa-button`) y los colores de la
 * sección, si no lleva los de la tienda.
 */
@Component({
  selector: '__PREFIX__-section-fields',
  imports: [FormsModule, ImageField, ImageTile, SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle, SectionItemsEditor, StoreColorSelect, StoreProductsEditor],
  templateUrl: './section-fields.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SectionFields {
  protected readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  readonly fields = computed(() => sectionType(this.section().type)?.fields ?? []);
  /** Un select por rol con tamaño de su tipo, con el elegido o el de fábrica. */
  readonly sizes = computed(() => {
    const section = this.section();
    return (Object.keys(sectionType(section.type)?.sizes ?? {}) as SizeRole[]).map((role) => ({ role, ...SIZE_ROLES[role], value: sectionSize(section, role) }));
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
    return this.section().settings[key] === true;
  }

  items(key: string): readonly SectionItem[] {
    const value = this.section().settings[key];
    return Array.isArray(value) ? value : [];
  }

  productCount(): number {
    const limit = this.section().settings['limit'];
    return typeof limit === 'number' ? limit : 0;
  }

  inputId(key: string): string {
    return `section-${this.section().id}-${key}`;
  }

  set(key: string, value: SettingValue): void {
    this.design.update(this.section().id, { [key]: value });
  }

  setNumber(key: string, value: string): void {
    const number = Number(value);
    if (value !== '' && Number.isFinite(number)) this.set(key, number);
  }

  /** Lo que se lee de un elemento en el resumen: su primer texto, o su nombre y su número. */
  itemSummary(field: ItemsField, item: SectionItem, index: number): string {
    const text = field.fields.find((itemField) => itemField.kind === 'text' && item[itemField.key]?.trim());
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
    const list = this.design.sections().find((section) => section.id === this.section().id)?.settings[listKey];
    if (!Array.isArray(list)) return;
    this.set(listKey, (list as readonly SectionItem[]).map((item, position) => (position === index ? { ...item, [key]: value } : item)));
  }

  onUploading(uploading: boolean): void {
    this.uploads.update((count) => count + (uploading ? 1 : -1));
  }

  setItemError(listKey: string, error: string): void {
    this.itemErrors.update((errors) => ({ ...errors, [listKey]: error }));
  }
}
