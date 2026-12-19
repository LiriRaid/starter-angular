import { ChangeDetectionStrategy, Component, computed, inject, input, model } from '@angular/core';

import { type SectionItem, type StoreSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { SaInput, SaModal } from '@shared/components';
import { sampleProducts, settingNumber } from '@shared/store-sections/section-content';
import { StorePreview } from './store-preview';
import { ImageField } from './image-field';

/** Edita nombre y precio de los productos de muestra sin agregar ni quitar elementos del catálogo. */
@Component({
  selector: '__PREFIX__-store-products-editor',
  imports: [SaInput, SaModal, StorePreview, ImageField],
  templateUrl: './store-products-editor.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreProductsEditor {
  private readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  readonly visible = model(false);

  private readonly current = computed(() => this.design.sections().find((section) => section.id === this.section().id) ?? this.section());
  readonly title = computed(() => `Productos · ${this.current().settings['heading'] ?? 'Catálogo'}`);
  readonly products = computed<readonly SectionItem[]>(() => {
    const section = this.current();
    const count = Math.min(24, Math.max(0, settingNumber(section, 'limit', 8)));
    const stored = section.settings['products'];
    const saved = Array.isArray(stored) ? stored as readonly SectionItem[] : [];
    return sampleProducts(count, saved).map((product, index) => ({ name: product.name, price: product.price.slice(1), ...(saved[index]?.['imageUrl'] ? { imageUrl: saved[index]['imageUrl'] } : {}) }));
  });
  readonly previewSections = computed(() => [{ ...this.current(), visible: true }]);
  readonly look = this.design.look;

  inputId(index: number, key: string): string {
    return ['product', this.section().id, index, key].join('-');
  }

  setProduct(index: number, key: 'name' | 'price' | 'imageUrl', value: string): void {
    const products = this.products().map((product, position) => (position === index ? { ...product, [key]: value } : product));
    this.design.update(this.section().id, { products });
  }
}
