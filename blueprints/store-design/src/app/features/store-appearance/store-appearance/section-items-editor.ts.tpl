import { ChangeDetectionStrategy, Component, ElementRef, computed, inject, input, model, signal } from '@angular/core';
import { mediaFolderFor } from '@shared/store-design/media-folders';
import { FormsModule } from '@angular/forms';

import { MAX_PAGES } from '@shared/store-design/store-pages';
import { isTemporaryImage, sectionSummary, type ItemsField, type SectionItem, type StoreSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { storeVariables, type StoreMode } from '@shared/store-design/store-theme';
import { SaButton, SaIcon, SaInput, SaModal, SaSelect, SaTextarea } from '@shared/components';
import { CardDragReorder, focusGrip } from '@shared/utils/card-drag-reorder';
import { ImageField } from '@shared/media-library/image-field';
import { LinkField } from './link-field';
import { StorePreview } from './store-preview';
import { SaTooltip } from '../../../shared/components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

/**
 * El modal de una lista de una sección (las diapositivas de un carrusel, las imágenes de «Cuatro imágenes»): una tarjeta
 * por elemento, con sus campos, que se reordena arrastrándola por su asa como las tarjetas de las secciones, y al lado
 * la vista previa de la sección, que sigue cada cambio. Los elementos no tienen id: durante un gesto se identifican por
 * su posición al empezarlo.
 */
@Component({
  selector: '__PREFIX__-section-items-editor',
  imports: [SaNativeButton, FormsModule, ImageField, LinkField, SaButton, SaIcon, SaInput, SaModal, SaSelect, SaTextarea, StorePreview, SaTooltip],
  templateUrl: './section-items-editor.html',
  styleUrls: ['./section-items-editor.css', './drag-cards.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SectionItemsEditor {
  private readonly design = inject(StoreDesignService);

  readonly section = input.required<StoreSection>();
  /** La carpeta de `site-images` de las imágenes de esta sección: la de su página, el logo o las colecciones. */
  protected readonly mediaFolder = computed(() => mediaFolderFor(this.section(), this.design.pages()));
  readonly field = input.required<ItemsField>();
  readonly visible = model(false);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  readonly drag = new CardDragReorder([]);
  /** Las fotos que se están subiendo: mientras haya una, ningún elemento cambia de lugar ni se quita y el modal no se cierra, para que caiga en el suyo. */
  readonly uploads = signal(0);

  /** La sección tal como está en el borrador: dos cambios seguidos se encadenan aunque el input aún no se haya actualizado. */
  private readonly current = computed(() => this.design.sections().find((section) => section.id === this.section().id) ?? this.section());

  readonly items = computed<readonly SectionItem[]>(() => {
    const value = this.current().settings[this.field().key];
    return Array.isArray(value) ? value : [];
  });
  readonly canAddItem = computed(() => {
    if (this.items().length >= this.field().max) return false;
    if (this.current().type !== 'header' || this.field().key !== 'links') return true;
    return this.design.pages().length < MAX_PAGES || this.design.pages().some((page) =>
      !this.items().some((item) => item['href'] === `/${page.slug}`),
    );
  });
  /** El primer elemento con una foto sin guardar, el único que lo avisa; -1 si no hay. */
  readonly firstTemporary = computed(() => this.items().findIndex((item) => Object.values(item).some(isTemporaryImage)));
  readonly title = computed(() => `${this.field().label} · ${sectionSummary(this.current())}`);
  /** Destinos publicados desde las páginas configuradas para la tienda. */
  readonly pageTargets = computed(() => {
    const pages = this.design.pages();
    const byPath = new Map(pages.map((page) => [`/${page.slug}`, page]));
    const header = this.design.sections().find((section) => section.type === 'header');
    const links = header?.settings['links'];
    const ordered = Array.isArray(links)
      ? links.flatMap((link) => {
          const href = String(link['href'] ?? '');
          const page = byPath.get(href === '/' || href === '#home' ? '/home' : href);
          return page ? [{ label: page.name, value: `/${page.slug}` }] : [];
        })
      : [];
    const included = new Set(ordered.map((target) => target.value));
    return [...ordered, ...pages.filter((page) => !included.has(`/${page.slug}`)).map((page) => ({ label: page.name, value: `/${page.slug}` }))];
  });
  readonly previewSections = computed(() => [{ ...this.current(), visible: true }]);
  readonly look = this.design.look;
  readonly previewBackground = computed(() => storeVariables(this.look())['--store-bg']);
  readonly previewScrollbar = computed(() => storeVariables(this.look())['--store-scrollbar-thumb']);

  showMode(mode: StoreMode): void {
    this.design.showMode(mode);
  }

  inputId(index: number, key: string): string {
    return ['item', this.section().id, this.field().key, index, key].join('-');
  }

  /** Solo los enlaces del header se editan con el selector de páginas. */
  isPageTarget(itemField: ItemsField['fields'][number]): boolean {
    return this.current().type === 'header' && this.field().key === 'links' && itemField.kind === 'link' && itemField.key === 'href';
  }

  targetValue(value: string): string {
    if (value === '/' || value === '#home') return '/home';
    return this.pageTargets().some((target) => target.value === value) ? value : '';
  }

  setItem(index: number, key: string, value: string): void {
    this.write(this.items().map((item, position) => (position === index ? { ...item, [key]: value } : item)));
  }

  onUploading(uploading: boolean): void {
    this.uploads.update((count) => count + (uploading ? 1 : -1));
  }

  addItem(): void {
    if (!this.canAddItem()) return;
    if (this.current().type === 'header' && this.field().key === 'links') {
      const unlinked = this.design.pages().find((page) => !this.items().some((item) => item['href'] === `/${page.slug}`));
      if (unlinked) {
        this.write([...this.items(), { label: unlinked.name, href: `/${unlinked.slug}` }]);
        return;
      }
      const used = new Set(this.design.pages().map((page) => page.slug));
      let suffix = 1;
      while (used.has(suffix === 1 ? 'page' : `page-${suffix}`)) suffix++;
      this.design.savePage('Nueva página', suffix === 1 ? 'page' : `page-${suffix}`);
      return;
    }
    this.write([...this.items(), Object.fromEntries(this.field().fields.map((itemField) => [itemField.key, '']))]);
  }

  removeItem(index: number): void {
    if (this.items().length <= this.field().min) return;
    this.write(this.items().filter((_, position) => position !== index));
  }

  /** Flecha arriba o abajo en el asa: mueve el elemento un lugar y deja el foco en su asa, en el lugar nuevo. */
  onGripKey(index: number, event: KeyboardEvent): void {
    const delta = event.key === 'ArrowUp' ? -1 : event.key === 'ArrowDown' ? 1 : 0;
    if (!delta) return;
    event.preventDefault();
    const items = this.items();
    this.drag.order.set(items.map((_, position) => String(position)));
    if (!this.drag.move(String(index), delta)) return;
    this.write(this.drag.order().map((position) => items[Number(position)] as SectionItem));
    focusGrip(this.host.nativeElement, `[data-item-index="${index + delta}"]`);
  }

  /** El orden se toma al empezar el gesto: las posiciones de los elementos tal como están ahora. */
  onDragStart(index: number, event: DragEvent): void {
    this.drag.order.set(this.items().map((_, position) => String(position)));
    this.drag.onDragStart(String(index), event);
  }

  onDrop(index: number, event: DragEvent): void {
    const dragged = this.drag.draggingId();
    this.drag.onDrop(String(index), event);
    // Solo un arrastre que empezó en un asa reordena: un archivo soltado sobre la tarjeta no.
    if (dragged === null || dragged === String(index)) return;
    const items = this.items();
    const moved = this.drag.order().map((position) => items[Number(position)]);
    if (moved.length === items.length && moved.every(Boolean)) this.write(moved as SectionItem[]);
  }

  private write(items: readonly SectionItem[]): void {
    this.design.update(this.section().id, { [this.field().key]: items });
  }
}
