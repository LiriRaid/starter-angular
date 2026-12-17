import { ChangeDetectionStrategy, Component, computed, inject, input, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { sectionType, type ItemsField, type SectionItem, type SettingValue, type StoreSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle } from '@shared/components';
import { ImageField } from './image-field';
import { SectionItemsEditor } from './section-items-editor';

/**
 * El formulario de una sección: un control por campo de su tipo. Cada cambio pasa por el contrato y se ve al instante en
 * la vista previa. Una lista (diapositivas, imágenes) se resume aquí y se edita en su modal, donde se reordena.
 */
@Component({
  selector: '__PREFIX__-section-fields',
  imports: [FormsModule, ImageField, SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle, SectionItemsEditor],
  templateUrl: './section-fields.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SectionFields {
  private readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  readonly fields = computed(() => sectionType(this.section().type)?.fields ?? []);
  /** La lista cuyo modal está abierto, por su clave. */
  readonly editing = signal<string | null>(null);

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

  hasImage(field: ItemsField): boolean {
    return field.fields.some((itemField) => itemField.kind === 'image');
  }

  itemImage(field: ItemsField, item: SectionItem): string {
    const image = field.fields.find((itemField) => itemField.kind === 'image');
    return image ? (item[image.key] ?? '') : '';
  }
}
