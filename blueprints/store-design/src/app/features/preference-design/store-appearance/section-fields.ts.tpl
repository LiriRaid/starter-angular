import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { sectionType, type ItemField, type SectionField, type SectionItem, type SettingValue, type StoreSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle } from '@shared/components';

type ItemsField = Extract<SectionField, { kind: 'items' }>;

/** El formulario de una sección: un control por campo de su tipo. Cada cambio pasa por el contrato y se ve al instante en la vista previa. */
@Component({
  selector: '__PREFIX__-section-fields',
  imports: [FormsModule, SaButton, SaIcon, SaInput, SaSelect, SaTextarea, SaToggle],
  templateUrl: './section-fields.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SectionFields {
  private readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  readonly fields = computed(() => sectionType(this.section().type)?.fields ?? []);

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

  inputId(key: string, index?: number, itemKey?: string): string {
    return ['section', this.section().id, key, index, itemKey].filter((part) => part !== undefined).join('-');
  }

  set(key: string, value: SettingValue): void {
    this.design.update(this.section().id, { [key]: value });
  }

  setNumber(key: string, value: string): void {
    const number = Number(value);
    if (value !== '' && Number.isFinite(number)) this.set(key, number);
  }

  setItem(field: ItemsField, index: number, itemField: ItemField, value: string): void {
    this.set(
      field.key,
      this.items(field.key).map((item, position) => (position === index ? { ...item, [itemField.key]: value } : item)),
    );
  }

  addItem(field: ItemsField): void {
    const blank = Object.fromEntries(field.fields.map((itemField) => [itemField.key, '']));
    this.set(field.key, [...this.items(field.key), blank]);
  }

  removeItem(field: ItemsField, index: number): void {
    this.set(
      field.key,
      this.items(field.key).filter((_, position) => position !== index),
    );
  }
}
