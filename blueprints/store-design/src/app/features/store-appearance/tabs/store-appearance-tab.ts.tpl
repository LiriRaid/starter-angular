import { storeVariables } from '@shared/store-design/store-theme';
import { FormsModule } from '@angular/forms';
import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, afterNextRender, computed, inject, signal } from '@angular/core';

import { MAX_SECTIONS, SECTION_GROUPS, SECTION_TYPES, createSection, sectionSummary, sectionType, type SectionType, type SectionTypeId, type StoreSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { MAX_PAGE_DESCRIPTION, pageDescriptionLength } from '@shared/store-design/store-pages';
import { SaButton, SaDivider, SaIcon, SaModal, SaInput, SaSelect, SaTabs, SaTextarea, SaToggle, SaTooltip, type SaTab } from '@shared/components';
import { CardDragReorder, focusGrip } from '@shared/utils/card-drag-reorder';
import { SectionFields } from '../store-appearance/section-fields';
import { StoreColors } from '../store-appearance/store-colors';
import { STORE_SCREENS, StorePreview, type StoreScreen } from '../store-appearance/store-preview';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

/** Debajo de esto las columnas ya no se encogen: la página hace scroll. */
export const MIN_PANE_HEIGHT = 320;

/** Medidas del contenedor que hace scroll, en px: su alto visible, lo que hay encima de la pestaña y lo que hay debajo. */
export interface PaneMetrics {
  readonly viewport: number;
  readonly top: number;
  readonly below: number;
}

/** El alto que les queda a las columnas para que la página quepa entera, sin scroll de más. */
export function remainingHeight({ viewport, top, below }: PaneMetrics): number {
  return Math.max(MIN_PANE_HEIGHT, Math.floor(viewport - top - below));
}

function scrollParent(element: HTMLElement): HTMLElement {
  for (let parent = element.parentElement; parent; parent = parent.parentElement) {
    if (/(auto|scroll)/.test(getComputedStyle(parent).overflowY)) return parent;
  }
  return document.documentElement;
}

const px = (value: string): number => Number.parseFloat(value) || 0;

/**
 * Lo que va debajo de la pestaña dentro del scroller: en cada ancestro, lo que sigue a la rama de la pestaña (hasta el
 * último hijo) más su relleno y su borde de abajo. Se mide por los hijos y no por la caja del ancestro, porque un
 * contenedor con `min-height: 100%` se estira y contaría su hueco vacío como contenido.
 */
function contentBelow(host: HTMLElement, scroller: HTMLElement): number {
  let below = 0;
  let branch: HTMLElement = host;
  for (let ancestor = host.parentElement; ancestor; ancestor = ancestor.parentElement) {
    const flow = Array.from(ancestor.children).filter((child) => !/^(absolute|fixed)$/.test(getComputedStyle(child).position));
    const bottomOf = (element: Element): number => element.getBoundingClientRect().bottom + px(getComputedStyle(element).marginBottom);
    const last = Math.max(bottomOf(branch), ...flow.map(bottomOf));
    const style = getComputedStyle(ancestor);
    below += last - bottomOf(branch) + px(style.paddingBottom) + px(style.borderBottomWidth);
    if (ancestor === scroller) break;
    branch = ancestor;
  }
  return below;
}

/**
 * Apariencia para Ecommerce: las secciones de la portada de la tienda y sus colores. Las secciones se agregan desde el catálogo de
 * tipos, se reordenan arrastrando la tarjeta por su asa, se abren con su chevron para editar sus ajustes y se ven al
 * instante en la vista previa. Se guardan con "Guardar cambios", en el mismo documento que el resto del diseño.
 *
 * En escritorio, editor y vista previa se ajustan al alto visible y se desplazan por separado; en pantallas estrechas el editor crece con la página.
 */
@Component({
  selector: '__PREFIX__-store-appearance-tab',
  imports: [SaNativeButton, FormsModule, SaInput, SaSelect, SaButton, SaDivider, SaIcon, SaModal, SaInput, SaSelect, SaTabs, SaTextarea, SaToggle, SaTooltip, SectionFields, StoreColors, StorePreview],
  templateUrl: './store-appearance-tab.html',
  styleUrls: ['./store-appearance-tab.css', '../store-appearance/drag-cards.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreAppearanceTab {
  readonly design = inject(StoreDesignService);
  readonly previewBackground = computed(() => storeVariables(this.design.look())['--store-bg']);
  readonly previewScrollbar = computed(() => storeVariables(this.design.look())['--store-scrollbar-thumb']);
  readonly pageOptions = computed(() => this.design.pages().map((page) => ({ label: page.name, value: page.id })));
  readonly pageDialog = signal(false);
  readonly editingPage = signal<string | undefined>(undefined);
  readonly pageName = signal('');
  readonly pageSlug = signal('');
  readonly pageDescription = signal('');
  protected readonly maxPageDescription = MAX_PAGE_DESCRIPTION;
  protected readonly descriptionLength = computed(() => pageDescriptionLength(this.pageDescription()));
  readonly pageError = signal('');

  openPageEditor(edit = false): void {
    const page = edit ? this.design.pages().find((item) => item.id === this.design.activePageId()) : undefined;
    this.editingPage.set(page?.id);
    this.pageName.set(page?.name ?? '');
    this.pageSlug.set(page?.slug ?? '');
    this.pageDescription.set(page?.description ?? '');
    this.pageError.set('');
    this.pageDialog.set(true);
  }

  savePage(): void {
    const error = this.design.savePage(this.pageName(), this.pageSlug(), this.editingPage(), this.pageDescription());
    this.pageError.set(error ?? '');
    if (!error) this.pageDialog.set(false);
  }

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  readonly panels: readonly SaTab[] = [
    { id: 'sections', label: 'Secciones', icon: 'LayoutGrid' },
    { id: 'colors', label: 'Colores', icon: 'Palette' },
  ];
  /** Lo que se edita en la columna de la izquierda. */
  readonly panel = signal<'sections' | 'colors'>('sections');

  /** El catálogo «Agregar sección»: los tipos bajo su grupo. */
  readonly catalog = SECTION_GROUPS.map((group) => ({
    ...group,
    types: SECTION_TYPES.filter((type) => type.group === group.id),
  }));
  readonly maxSections = MAX_SECTIONS;
  /** El tipo elegido en el catálogo, el que suma el botón «Agregar»; ninguno al abrirlo. */
  readonly selected = signal<SectionTypeId | null>(null);
  /** El tipo que se señala ahora con el ratón o con el teclado. */
  readonly pointed = signal<SectionTypeId | null>(null);
  /** El tipo que se ve en la vista previa del catálogo: el que se señala y, si no, el elegido. */
  readonly previewType = computed<SectionTypeId>(() => this.pointed() ?? this.selected() ?? 'text');
  readonly previewed = computed(() => sectionType(this.previewType()));
  /** La sección tal como se agregaría: con los valores de fábrica de su tipo. Un header lleva otras debajo, para ver qué hace al bajar. */
  readonly previewSections = computed(() => {
    const section = createSection(this.previewType(), 'catalog-preview');
    return section.type === 'header' ? [section, createSection('image-banner', 'catalog-banner'), createSection('catalog', 'catalog-products')] : [section];
  });
  readonly drag = new CardDragReorder([]);
  readonly catalogOpen = signal(false);
  readonly device = signal<'desktop' | 'mobile'>('desktop');
  protected readonly screens = STORE_SCREENS;
  protected readonly screen = signal<StoreScreen | ''>('');
  readonly paneHeight = signal<number | null>(null);

  constructor() {
    const destroyRef = inject(DestroyRef);
    afterNextRender(() => {
      const host = this.host.nativeElement;
      const scroller = scrollParent(host);
      const measure = (): void => {
        const hostRect = host.getBoundingClientRect();
        const scrollerTop = scroller === document.documentElement ? 0 : scroller.getBoundingClientRect().top;
        const top = hostRect.top - scrollerTop + scroller.scrollTop;
        this.paneHeight.set(
          remainingHeight({
            viewport: scroller.clientHeight,
            top,
            below: contentBelow(host, scroller),
          }),
        );
      };
      measure();
      if (typeof ResizeObserver === 'undefined') return;
      // El scroller cambia con la ventana; los ancestros, cuando cambia lo que va antes o después (un aviso en el pie).
      const observer = new ResizeObserver(measure);
      for (let element: HTMLElement | null = host.parentElement; element; element = element === scroller ? null : element.parentElement) observer.observe(element);
      destroyRef.onDestroy(() => observer.disconnect());
    });
  }

  showPanel(id: string): void {
    this.panel.set(id === 'colors' ? 'colors' : 'sections');
  }

  typeOf(section: StoreSection): SectionType | undefined {
    return sectionType(section.type);
  }

  summary(section: StoreSection): string {
    return sectionSummary(section);
  }

  openCatalog(): void {
    this.selected.set(null);
    this.pointed.set(null);
    this.catalogOpen.set(true);
  }

  /** Un tipo que solo admite una sección y ya está en la portada. */
  isTaken(type: SectionTypeId): boolean {
    return this.design.pinnedOf(type) !== undefined;
  }

  addSelected(): void {
    const type = this.selected();
    if (type) this.add(type);
  }

  /** Flecha arriba o abajo en el asa: mueve la sección un lugar y deja el foco en su asa. */
  onGripKey(id: string, event: KeyboardEvent): void {
    const delta = event.key === 'ArrowUp' ? -1 : event.key === 'ArrowDown' ? 1 : 0;
    if (!delta) return;
    event.preventDefault();
    this.drag.order.set(this.design.pageSections().map((section) => section.id));
    if (!this.drag.move(id, delta)) return;
    this.design.reorderPage(this.drag.order());
    focusGrip(this.host.nativeElement, `[data-section-id="${id}"]`);
  }

  add(type: SectionTypeId): void {
    this.design.add(type);
    this.catalogOpen.set(false);
  }

  /** El orden se toma al empezar el gesto: el de las secciones tal como están ahora. */
  onDragStart(id: string, event: DragEvent): void {
    this.drag.order.set(this.design.pageSections().map((section) => section.id));
    this.drag.onDragStart(id, event);
  }

  onDrop(id: string, event: DragEvent): void {
    this.drag.onDrop(id, event);
    this.design.reorderPage(this.drag.order());
  }
}
