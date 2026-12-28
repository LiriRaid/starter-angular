import {
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  computed,
  inject,
  input,
  model,
  signal,
} from '@angular/core';

import { type SectionItem, type StoreSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { SaIcon, SaInput, SaModal } from '@shared/components';
import { CardDragReorder, focusGrip } from '@shared/utils/card-drag-reorder';
import {
  formatStorePrice,
  sampleProducts,
  settingNumber,
  settingText,
  shownProducts,
  STORE_CURRENCY_SYMBOL,
} from '@shared/store-sections/section-content';
import { STORE_PRODUCTS } from '@shared/store-sections/store-products';
import { StorePreview } from './store-preview';
import { ImageField } from '@shared/media-library/image-field';
import { SaTooltip } from '../../../shared/components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

/**
 * Lo que sale en una sección de productos. Con catálogo, los productos publicadas que dibuja, solo para verlas; sin él, los
 * productos de muestra, con su foto, nombre y precio para editar.
 */
@Component({
  selector: '__PREFIX__-store-products-editor',
  imports: [SaNativeButton, SaIcon, SaInput, SaModal, StorePreview, ImageField, SaTooltip],
  templateUrl: './store-products-editor.html',
  styleUrls: ['./section-items-editor.css', './drag-cards.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreProductsEditor {
  private readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  readonly visible = model(false);

  private readonly current = computed(
    () =>
      this.design.sections().find((section) => section.id === this.section().id) ?? this.section(),
  );
  readonly title = computed(
    () => `Productos · ${this.current().settings['heading'] ?? 'Catálogo'}`,
  );
  readonly products = computed<readonly SectionItem[]>(() => {
    const section = this.current();
    const count = Math.min(24, Math.max(0, settingNumber(section, 'limit', 8)));
    const stored = section.settings['products'];
    const saved = Array.isArray(stored) ? (stored as readonly SectionItem[]) : [];
    return sampleProducts(count, saved).map((product, index) => ({
      name: product.name,
      price: product.amount.toFixed(2),
      ...(saved[index]?.['imageUrl'] ? { imageUrl: saved[index]['imageUrl'] } : {}),
    }));
  });
  private readonly catalog = inject(STORE_PRODUCTS, { optional: true });
  /** Los productos publicadas que dibuja la sección; `null` sin catálogo, y entonces se editan las de muestra. */
  readonly shown = computed(() => {
    const catalog = this.catalog?.();
    return catalog ? shownProducts(catalog, this.current()) : null;
  });
  readonly emptyReason = computed(() =>
    settingText(this.current(), 'source') === 'featured'
      ? 'Ningún producto coincide: marca alguna como destacada en Productos.'
      : 'Ningún producto coincide: no hay ninguna publicada con existencias.',
  );
  readonly price = formatStorePrice;
  readonly previewSections = computed(() => [{ ...this.current(), visible: true }]);
  readonly look = this.design.look;
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  readonly drag = new CardDragReorder([]);
  /** Las fotos que se están subiendo: la foto cae en el producto de su posición, así que mientras haya una no se reordena. */
  readonly uploads = signal(0);

  onUploading(uploading: boolean): void {
    this.uploads.update((count) => count + (uploading ? 1 : -1));
  }
  readonly currencySymbol = STORE_CURRENCY_SYMBOL;

  inputId(index: number, key: string): string {
    return ['product', this.section().id, index, key].join('-');
  }

  setProduct(index: number, key: 'name' | 'price' | 'imageUrl', value: string): void {
    const products = this.products().map((product, position) =>
      position === index ? { ...product, [key]: value } : product,
    );
    this.design.update(this.section().id, { products });
  }

  /** Flecha arriba o abajo en el asa: mueve el producto un lugar y deja el foco en su asa. */
  onGripKey(index: number, event: KeyboardEvent): void {
    const delta = event.key === 'ArrowUp' ? -1 : event.key === 'ArrowDown' ? 1 : 0;
    if (!delta || this.uploads() > 0) return;
    event.preventDefault();
    this.drag.order.set(this.products().map((_, position) => String(position)));
    if (!this.drag.move(String(index), delta)) return;
    this.writeOrder();
    focusGrip(this.host.nativeElement, `[data-product-index="${index + delta}"]`);
  }

  /** El orden se toma al empezar el gesto: las posiciones de los productos tal como están ahora. */
  onDragStart(index: number, event: DragEvent): void {
    if (this.uploads() > 0) return;
    this.drag.order.set(this.products().map((_, position) => String(position)));
    this.drag.onDragStart(String(index), event);
  }

  onDrop(index: number, event: DragEvent): void {
    const dragged = this.drag.draggingId();
    this.drag.onDrop(String(index), event);
    // Solo un arrastre que empezó en un asa reordena: un archivo soltado sobre la tarjeta no.
    if (dragged !== null && dragged !== String(index)) this.writeOrder();
  }

  private writeOrder(): void {
    const products = this.products();
    const moved = this.drag.order().map((position) => products[Number(position)]);
    if (moved.length === products.length && moved.every(Boolean)) {
      this.design.update(this.section().id, { products: moved as SectionItem[] });
    }
  }
}
