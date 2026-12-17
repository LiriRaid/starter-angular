import { ChangeDetectionStrategy, Component, ElementRef, computed, inject, signal } from '@angular/core';

import { SECTION_GROUPS, SECTION_TYPES, createSection, sectionSummary, sectionType, type SectionType, type SectionTypeId, type StoreSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { SaButton, SaIcon, SaModal } from '@shared/components';
import { CardDragReorder, focusGrip } from '@shared/utils/card-drag-reorder';
import { SectionFields } from '../store-appearance/section-fields';
import { StorePreview } from '../store-appearance/store-preview';

/**
 * Apariencia para Ecommerce (ADR-0030): las secciones de la portada de la tienda. Se agregan desde el catálogo de
 * tipos, se reordenan arrastrando la tarjeta por su asa, se abren con su chevron para editar sus ajustes y se ven al
 * instante en la vista previa. Se guardan con "Guardar cambios", en el mismo documento que el resto del diseño.
 */
@Component({
  selector: '__PREFIX__-store-appearance-tab',
  imports: [SaButton, SaIcon, SaModal, SectionFields, StorePreview],
  templateUrl: './store-appearance-tab.html',
  styleUrls: ['./store-appearance-tab.css', '../store-appearance/drag-cards.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreAppearanceTab {
  readonly design = inject(StoreDesignService);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  /** El catálogo «Agregar sección»: los tipos bajo su grupo. */
  readonly catalog = SECTION_GROUPS.map((group) => ({ ...group, types: SECTION_TYPES.filter((type) => type.group === group.id) }));
  /** El tipo que se ve en la vista previa del catálogo: el último que se señaló con el ratón o con el teclado. */
  readonly previewType = signal<SectionTypeId>(SECTION_TYPES[0]?.id ?? 'text');
  readonly previewed = computed(() => sectionType(this.previewType()));
  /** La sección tal como se agregaría: con los valores de fábrica de su tipo. */
  readonly previewSections = computed(() => [createSection(this.previewType(), 'catalog-preview')]);
  readonly drag = new CardDragReorder([]);
  readonly catalogOpen = signal(false);
  readonly device = signal<'desktop' | 'mobile'>('desktop');

  typeOf(section: StoreSection): SectionType | undefined {
    return sectionType(section.type);
  }

  summary(section: StoreSection): string {
    return sectionSummary(section);
  }

  /** Con qué se señaló la última opción del catálogo: en una pantalla táctil, el primer toque solo la muestra. */
  private pointerType = '';

  notePointer(event: PointerEvent): void {
    this.pointerType = event.pointerType;
  }

  choose(type: SectionTypeId): void {
    if (this.pointerType === 'touch' && this.previewType() !== type) this.previewType.set(type);
    else this.add(type);
    this.pointerType = '';
  }

  /** Flecha arriba o abajo en el asa: mueve la sección un lugar y deja el foco en su asa. */
  onGripKey(id: string, event: KeyboardEvent): void {
    const delta = event.key === 'ArrowUp' ? -1 : event.key === 'ArrowDown' ? 1 : 0;
    if (!delta) return;
    event.preventDefault();
    this.drag.order.set(this.design.sections().map((section) => section.id));
    if (!this.drag.move(id, delta)) return;
    this.design.reorder(this.drag.order());
    focusGrip(this.host.nativeElement, `[data-section-id="${id}"]`);
  }

  add(type: SectionTypeId): void {
    this.design.add(type);
    this.catalogOpen.set(false);
  }

  /** El orden se toma al empezar el gesto: el de las secciones tal como están ahora. */
  onDragStart(id: string, event: DragEvent): void {
    this.drag.order.set(this.design.sections().map((section) => section.id));
    this.drag.onDragStart(id, event);
  }

  onDrop(id: string, event: DragEvent): void {
    this.drag.onDrop(id, event);
    this.design.reorder(this.drag.order());
  }
}
