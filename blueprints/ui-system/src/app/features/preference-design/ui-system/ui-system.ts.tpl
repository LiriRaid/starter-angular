import { NgComponentOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, Injector, type Signal, type Type, computed, inject, signal } from '@angular/core';
import { FormControl, ReactiveFormsModule } from '@angular/forms';

import {
  SaAvatar, // uis(avatar)
  SaButton,
  SaCarousel, // uis(carousel)
  SaCarouselItem, // uis(carousel)
  SaCheckbox, // uis(checkbox)
  SaDatepicker, // uis(datepicker)
  SaDivider, // uis(divider)
  SaDrawer, // uis(drawer)
  SaIcon, // uis(icon)
  SaImageUpload, // uis(image-upload)
  SaInput, // uis(input)
  SaMediaPreview, // uis(media-preview)
  SaModal, // uis(modal)
  SaPopover, // uis(popover)
  SaPreview, // uis(preview)
  SaReorderList, // uis(reorder-list)
  SaSearch, // uis(search)
  SaSectionNav, // uis(section-nav)
  SaSelect, // uis(select)
  SaSelectableItem, // uis(selectable-item)
  SaSiteHeader, // uis(site-header)
  SaTable, // uis(table)
  SaTabs, // uis(tabs)
  SaTextarea, // uis(textarea)
  SaThemeColorPicker, // uis(theme-color-picker)
  SaTimeline, // uis(timeline)
  SaToggle,
  SaTooltip, // uis(tooltip)
  SaWeeklySchedule, // uis(weekly-schedule)
  type SaTab, // uis(tabs)
  SaConversationCard, // uis(conversation-card)
  SaChip, // uis(chip)
  SaDonut, // uis(donut)
  SaKpiGrid, // uis(kpi-grid)
  SaPageHero, // uis(page-hero)
  SaPaginator, // uis(paginator)
  SaSkeletonRegion, // uis(skeleton-region)
  SaThreadFind, // uis(thread-find)
} from '@shared/components';
import { AlertService } from '@shared/services'; // uis(toast)
import { SA_COMPONENT_DEFAULTS, type ComponentDefaults } from '@core/component-defaults/component-defaults';
import type { ToastPosition } from '@shared/components/sa-toast/sa-toast.types'; // uis(toast)
import { ACTIONS, UI_COMPONENTS, codeOfVariant, groupsOf, type UiComponentEntry, type UiOption, type UiVariant } from './ui-system.catalog';
import { inputsOf, type UiProps } from './ui-system.code';
import { pendingFrom } from '@shared/utils/skeleton-rows'; // uis(skeleton-region)
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

// uis:begin(modal)
/** Lo que recibe el modal de la vista previa: las propiedades de la variante elegida y de los interruptores. */
interface ModalInputs {
  readonly width?: string;
  readonly variant?: 'default' | 'preview';
  readonly showFooter?: boolean;
  readonly closable?: boolean;
  readonly dismissableMask?: boolean;
  readonly draggable?: boolean;
  readonly resizable?: boolean;
  readonly titleIcon?: string;
  readonly titleDotColor?: string;
  readonly flush?: boolean;
}
// uis:end

// uis:begin(drawer)
/** Lo que recibe el panel de la vista previa. */
interface DrawerInputs {
  readonly position?: 'left' | 'right' | 'top' | 'bottom' | 'full';
  readonly width?: string;
  readonly closable?: boolean;
  readonly dismissible?: boolean;
  readonly closeOnEscape?: boolean;
  readonly density?: 'comfortable' | 'compact';
  readonly flush?: boolean;
  readonly closeIcon?: string;
  readonly closeLabel?: string;
}
// uis:end

// uis:begin(skeleton-region)
/** Las pistas de una lista como las manda el API (ver `skeleton-rows.ts`). */
const SKELETON_HINTS: Readonly<Record<string, number | string>> = {
  rows: 3,
  'rows:0:name': '190 270',
  'rows:0:email': '1050',
  'rows:1:name': '320 380',
  'rows:1:email': '1210',
  'rows:2:name': '270 340',
  'rows:2:email': '1120',
};
// uis:end

const REORDER_ITEMS: string[] = ['Recibido', 'En preparación', 'Enviado', 'Entregado']; // uis(reorder-list)

const entryOf = (id: string): UiComponentEntry => {
  const entry = UI_COMPONENTS.find((candidate) => candidate.id === id);
  if (!entry) throw new Error(`El catálogo del UI System no tiene "${id}".`);
  return entry;
};

/**
 * El UI System: el catálogo de los componentes `sa-` instalados, cada uno con todas
 * sus variantes a la vista, el código de la que se elige y los tokens de la pestaña UI que lo cambian.
 * Las variantes son solo de este catálogo: los tokens (radio, tamaño de botones, densidad, tamaño de
 * fuente) siguen cambiando por variables CSS y todas las vistas previas los siguen.
 */
@Component({
  selector: '__PREFIX__-ui-system',
  imports: [SaNativeButton, 
    NgComponentOutlet,
    ReactiveFormsModule,
    SaButton,
    SaCarousel, // uis(carousel)
    SaCarouselItem, // uis(carousel)
    SaCheckbox, // uis(checkbox)
    SaDrawer, // uis(drawer)
    SaInput, // uis(input)
    SaMediaPreview, // uis(media-preview)
    SaModal, // uis(modal)
    SaReorderList, // uis(reorder-list)
    SaSearch, // uis(search)
    SaSelect, // uis(select)
    SaSiteHeader, // uis(site-header)
    SaTabs, // uis(tabs)
    SaToggle,
    SaTooltip, // uis(tooltip)
    SaSkeletonRegion, // uis(skeleton-region)
  ],
  templateUrl: './ui-system.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class UiSystem {
  private readonly alertService = inject(AlertService); // uis(toast)

  readonly components = UI_COMPONENTS;
  readonly groupsOf = groupsOf;
  /** El componente que pinta, tal cual, las variantes de cada tarjeta (el resto tiene su propia plantilla). */
  readonly outlets: Readonly<Record<string, Type<unknown>>> = {
    icon: SaIcon, // uis(icon)
    button: SaButton,
    input: SaInput, // uis(input)
    textarea: SaTextarea, // uis(textarea)
    select: SaSelect, // uis(select)
    toggle: SaToggle,
    avatar: SaAvatar, // uis(avatar)
    divider: SaDivider, // uis(divider)
    popover: SaPopover, // uis(popover)
    'theme-color-picker': SaThemeColorPicker, // uis(theme-color-picker)
    table: SaTable, // uis(table)
    datepicker: SaDatepicker, // uis(datepicker)
    'section-nav': SaSectionNav, // uis(section-nav)
    'selectable-item': SaSelectableItem, // uis(selectable-item)
    preview: SaPreview, // uis(preview)
    'image-upload': SaImageUpload, // uis(image-upload)
    'weekly-schedule': SaWeeklySchedule, // uis(weekly-schedule)
    carousel: SaCarousel, // uis(carousel)
    timeline: SaTimeline, // uis(timeline)
    'conversation-card': SaConversationCard, // uis(conversation-card)
    'chip': SaChip, // uis(chip)
    'donut': SaDonut, // uis(donut)
    'kpi-grid': SaKpiGrid, // uis(kpi-grid)
    'page-hero': SaPageHero, // uis(page-hero)
    'paginator': SaPaginator, // uis(paginator)
    'thread-find': SaThreadFind, // uis(thread-find)
  };

  private readonly injector = inject(Injector);

  /**
   * Lo que ven las vistas previas de una tarjeta con `bySection`: los defaults de la aplicación sin los de ese componente, para que
   * cada vista previa muestre solo lo suyo y las secciones no cambien con lo que el proyecto tenga guardado.
   */
  private readonly previewInjectors: Readonly<Record<string, Injector>> = Object.fromEntries(
    UI_COMPONENTS.filter((entry) => entry.bySection).map((entry) => {
      const all = this.injector.get(SA_COMPONENT_DEFAULTS);
      const seen = computed<ComponentDefaults>(() => {
        const { [entry.id]: _own, ...others } = all();
        return others;
      });
      return [entry.id, Injector.create({ parent: this.injector, providers: [{ provide: SA_COMPONENT_DEFAULTS, useValue: seen }] })];
    }),
  );

  /** El inyector con el que se pintan las vistas previas de la tarjeta, sin los defaults; ninguno si la tarjeta los deja pasar. */
  defaultsInjectorOf(entry: UiComponentEntry): Injector | undefined {
    return this.previewInjectors[entry.id];
  }

  /** Lo que se escribe en el buscador. */
  readonly query = signal('');
  // uis:begin(search)
  /** El control del buscador de la vista previa. */
  readonly searchControl = new FormControl('');
  /** El control del buscador colapsable, aparte: lo que se escribe ahí no aparece en los otros modos. */
  readonly collapsibleSearchControl = new FormControl('');
  /** Los buscadores colapsables (por variante) que están abiertos. */
  private readonly openedSearches = signal<ReadonlySet<string>>(new Set());

  /**
   * El modo con el que se dibuja el buscador de una variante. El colapsado funciona como el del sidebar:
   * el botón avisa, la vista decide el modo y el componente enfoca el campo al abrirse.
   */
  searchModeOf(item: UiVariant): string {
    const mode = String(item.inputs['mode'] ?? 'input');
    return mode === 'collapsed' && this.openedSearches().has(item.id) ? 'input' : mode;
  }

  searchControlOf(item: UiVariant): FormControl<string | null> {
    return item.inputs['mode'] === 'collapsed' ? this.collapsibleSearchControl : this.searchControl;
  }

  expandSearch(item: UiVariant): void {
    if (item.inputs['mode'] !== 'collapsed') return;
    this.openedSearches.update((current) => new Set(current).add(item.id));
  }

  /** Se cierra con Escape (borrando lo escrito) o al perder el foco vacío; con texto se queda abierto para no esconder un filtro activo. */
  collapseSearch(item: UiVariant, clear = false): void {
    if (item.inputs['mode'] !== 'collapsed') return;
    if (clear) this.collapsibleSearchControl.setValue('');
    if (this.collapsibleSearchControl.value) return;
    this.openedSearches.update((current) => {
      const next = new Set(current);
      next.delete(item.id);
      return next;
    });
  }

  /** Solo el campo al perder el foco colapsa: el botón, al desmontarse en el cambio de modo, también lo pierde. */
  onSearchFocusOut(item: UiVariant, event: FocusEvent): void {
    if ((event.target as Element | null)?.tagName === 'INPUT') this.collapseSearch(item);
  }
  // uis:end
  // uis:begin(reorder-list)
  /** Los elementos de cada lista reordenable de ejemplo, por variante: arrastrar en una no mueve la otra. */
  private readonly reorderItems = signal<Readonly<Record<string, string[]>>>({});
  readonly byText = (item: string): string => item;

  reorderItemsOf(item: UiVariant): string[] {
    return this.reorderItems()[item.id] ?? REORDER_ITEMS;
  }

  setReorderItems(item: UiVariant, items: string[]): void {
    this.reorderItems.update((current) => ({ ...current, [item.id]: items }));
  }
  // uis:end
  // uis:begin(media-preview)
  /** La variante del visor de medios que está abierta. */
  readonly openMedia = signal<string | null>(null);
  // uis:end
  // uis:begin(carousel)
  readonly carouselCards = ['Bolso de cuero', 'Cinturón trenzado', 'Cartera mini', 'Libreta A5'];
  // uis:end
  // uis:begin(skeleton-region)
  /** Si la tarjeta de «de cargando a listo» está cargando. */
  readonly skeletonLoading = signal(true);
  /** Tres filas de relleno con lo que anunciaría tu API: el largo de cada palabra, nunca el texto. */
  readonly skeletonRows = pendingFrom((key) => SKELETON_HINTS[key] ?? null, 'rows', { name: 'Nombre', email: 'correo' }, 3);
  // uis:end
  // uis:begin(site-header)
  /** Los bloques de la página de ejemplo, para que haya por dónde bajar. */
  readonly siteHeaderBlocks = [1, 2, 3, 4, 5];
  // uis:end
  /** Los componentes cuya vista previa está oculta. */
  private readonly hidden = signal<ReadonlySet<string>>(new Set());
  /** La variante elegida de cada componente (su id); sin elegir, la primera. */
  private readonly chosen = signal<Readonly<Record<string, string>>>({});
  /** El estado de los interruptores de modal y panel, por `componente/opción`. */
  private readonly switches = signal<Readonly<Record<string, boolean>>>({});
  /** La sección elegida de cada tarjeta que se muestra por secciones (`bySection`); sin elegir, la primera. */
  private readonly sectionChoice = signal<Readonly<Record<string, string>>>({});
  /** Los componentes cuyo código de todas las variantes está desplegado. */
  private readonly codeOpen = signal<ReadonlySet<string>>(new Set());
  // uis:begin(tabs)
  /** La pestaña activa de cada ejemplo, por variante: ninguno comparte estado con otro. */
  private readonly ownActive = signal<Readonly<Record<string, string>>>({});
  // uis:end
  // uis:begin(input)
  /** Las contraseñas que se están viendo, por variante. */
  private readonly shownPasswords = signal<ReadonlySet<string>>(new Set());
  // uis:end

  readonly filtered = computed(() => {
    const text = this.query().trim().toLowerCase();
    if (!text) return this.components;
    return this.components.filter((entry) => `${entry.label} ${entry.selector} ${entry.description}`.toLowerCase().includes(text));
  });

  // Datos de las vistas previas.
  // uis:begin(modal)
  readonly modalOpen = signal(false);
  // uis:end
  // uis:begin(drawer)
  readonly drawerOpen = signal(false);
  // uis:end
  // uis:begin(tabs)
  readonly tabs: readonly SaTab[] = [
    { id: 'one', label: 'Uno' },
    { id: 'two', label: 'Dos' },
    { id: 'three', label: 'Tres' },
  ];
  readonly iconTabs: readonly SaTab[] = [
    { id: 'one', label: 'Uno', icon: 'Home' },
    { id: 'two', label: 'Dos', icon: 'Search' },
    { id: 'three', label: 'Tres', icon: 'Settings' },
  ];
  readonly countTabs: readonly SaTab[] = [
    { id: 'one', label: 'Todos', count: 12 },
    { id: 'two', label: 'Pendientes', count: 3, countTone: 'danger' },
    { id: 'three', label: 'Cerrados' },
  ];
  readonly manyIconTabs: readonly SaTab[] = [
    { id: 'one', label: 'Uno', icon: 'Home' },
    { id: 'two', label: 'Dos', icon: 'Search' },
    { id: 'three', label: 'Tres', icon: 'Users' },
    { id: 'four', label: 'Cuatro', icon: 'MessageCircle' },
    { id: 'five', label: 'Cinco', icon: 'Bell' },
    { id: 'six', label: 'Seis', icon: 'Folder' },
    { id: 'seven', label: 'Siete', icon: 'FileText' },
    { id: 'eight', label: 'Ocho', icon: 'Settings' },
  ];
  readonly manyCountTabs: readonly SaTab[] = [
    { id: 'one', label: 'Todos', count: 128 },
    { id: 'two', label: 'Pendientes', count: 12, countTone: 'danger' },
    { id: 'three', label: 'En curso', count: 24 },
    { id: 'four', label: 'Resueltos', count: 80 },
    { id: 'five', label: 'Archivados', count: 6 },
    { id: 'six', label: 'Borradores', count: 3 },
    { id: 'seven', label: 'Eliminados', count: 1 },
    { id: 'eight', label: 'Spam', count: 9 },
  ];
  // uis:end
  readonly actionItems = ACTIONS;
  // uis:begin(select)
  /** Un control por selector de solo lectura de la vista previa, con un valor elegido para que se vea cómo luce. */
  readonly readonlySelects: Readonly<Record<string, FormControl<unknown>>> = Object.fromEntries(
    entryOf('select')
      .variants.filter((item) => item.props['readonlyInput'] === true)
      .map((item) => [item.id, new FormControl<unknown>('pro')]),
  );
  // uis:end
  // uis:begin(checkbox)
  /** Un control por casilla de la vista previa: su estado sale de la variante. */
  readonly checkboxes: Readonly<Record<string, FormControl<boolean | null>>> = Object.fromEntries(
    entryOf('checkbox').variants.map((item) => [item.id, new FormControl({ value: item.props['checked'] === true, disabled: item.props['disabled'] === true })]),
  );
  // uis:end

  /** El código de todas las variantes de cada componente, uno por tarjeta: solo cambia con los interruptores de esa tarjeta. */
  readonly allCode: Readonly<Record<string, Signal<string>>> = Object.fromEntries(UI_COMPONENTS.map((entry) => [entry.id, computed(() => this.allCodeOf(entry))]));

  /** Lo que recibe el modal abierto y el panel abierto. */
  readonly modalInputs = computed(() => inputsOf(this.propsOf(entryOf('modal'))) as ModalInputs); // uis(modal)
  readonly drawerInputs = computed(() => inputsOf(this.propsOf(entryOf('drawer'))) as DrawerInputs); // uis(drawer)
  readonly drawerFooter = computed(() => this.isOptionActive(entryOf('drawer'), 'footer')); // uis(drawer)
  readonly drawerLong = computed(() => this.isOptionActive(entryOf('drawer'), 'long')); // uis(drawer)
  readonly modalLong = computed(() => this.isOptionActive(entryOf('modal'), 'long')); // uis(modal)
  // uis:begin(modal|drawer)
  /** Un texto largo para ver la barra de desplazamiento en el borde del modal y del panel. */
  readonly longText = Array.from({ length: 24 }, (_, index) => `Línea ${index + 1} de un contenido largo que se desplaza.`);
  // uis:end

  isShown(id: string): boolean {
    return !this.hidden().has(id);
  }

  setShown(id: string, shown: boolean): void {
    this.hidden.update((current) => {
      const next = new Set(current);
      if (shown) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  /** La variante elegida de un componente. */
  selectedOf(entry: UiComponentEntry): UiVariant {
    return entry.variants.find((item) => item.id === this.chosen()[entry.id]) ?? entry.variants[0];
  }

  isSelected(entry: UiComponentEntry, item: UiVariant): boolean {
    return this.selectedOf(entry).id === item.id;
  }

  choose(entry: UiComponentEntry, item: UiVariant): void {
    this.chosen.update((current) => ({ ...current, [entry.id]: item.id }));
  }

  /** Los interruptores que se ven: los de la sección que está a la vista y los que no son de ninguna, y solo los que le cambian algo a la variante elegida. */
  optionsShown(entry: UiComponentEntry): readonly UiOption[] {
    const name = this.groupsShown(entry)[0].name;
    const chosen = this.selectedOf(entry);
    return (entry.options ?? []).filter((option) => (!option.section || option.section === name) && (!option.appliesTo || option.appliesTo.includes(chosen.id)));
  }

  /** Los interruptores que cuentan para una variante: los de su grupo y los que no son de ninguno, y solo si le cambian algo. */
  private optionsOf(entry: UiComponentEntry, item: UiVariant): readonly UiOption[] {
    return (entry.options ?? []).filter((option) => (!option.section || option.section === item.group) && (!option.appliesTo || option.appliesTo.includes(item.id)));
  }

  /** Si un interruptor está encendido y cuenta para la variante que se muestra (lo que se enciende en otra sección no se arrastra). */
  private isOptionActive(entry: UiComponentEntry, id: string): boolean {
    return this.optionsOf(entry, this.selectedOf(entry)).some((option) => option.id === id) && this.isOptionOn(entry, { id });
  }

  isOptionOn(entry: UiComponentEntry, option: Pick<UiOption, 'id'> & Partial<UiOption>): boolean {
    const declared = entry.options?.find((candidate) => candidate.id === option.id)?.startsOn ?? false;
    return this.switches()[`${entry.id}/${option.id}`] ?? declared;
  }

  setOption(entry: UiComponentEntry, option: UiOption, on: boolean): void {
    this.switches.update((current) => ({ ...current, [`${entry.id}/${option.id}`]: on }));
  }

  /** Los grupos de variantes que muestra la tarjeta: todos, o solo el de la sección elegida si se muestra por secciones. */
  groupsShown(entry: UiComponentEntry): ReturnType<typeof groupsOf> {
    const groups = groupsOf(entry);
    if (!entry.bySection) return groups;
    const chosen = this.sectionChoice()[entry.id];
    return [groups.find((group) => group.name === chosen) ?? groups[0]];
  }

  /** Si el grupo es la sección que se está viendo en una tarjeta por secciones. */
  isSection(entry: UiComponentEntry, name: string): boolean {
    return this.groupsShown(entry)[0].name === name;
  }

  /** Cambia la sección de una tarjeta y deja elegida la primera variante de esa sección, para que el código siga lo que se ve. */
  setSection(entry: UiComponentEntry, name: string): void {
    const group = groupsOf(entry).find((candidate) => candidate.name === name);
    if (!group) return;
    this.sectionChoice.update((current) => ({ ...current, [entry.id]: name }));
    this.choose(entry, group.variants[0]);
  }

  isCodeOpen(id: string): boolean {
    return this.codeOpen().has(id);
  }

  toggleCode(id: string): void {
    this.codeOpen.update((current) => {
      const next = new Set(current);
      if (!next.delete(id)) next.add(id);
      return next;
    });
  }

  // uis:begin(tabs)
  /** La pestaña activa de un ejemplo: la suya, que empieza en la primera. */
  activeOf(item: UiVariant): string {
    return this.ownActive()[item.id] ?? 'one';
  }
  // uis:end

  // uis:begin(tabs)
  setActive(item: UiVariant, id: string): void {
    this.ownActive.update((current) => ({ ...current, [item.id]: id }));
  }
  // uis:end

  // uis:begin(input)
  isPasswordShown(item: UiVariant): boolean {
    return this.shownPasswords().has(item.id);
  }
  // uis:end

  // uis:begin(input)
  togglePassword(item: UiVariant): void {
    this.shownPasswords.update((current) => {
      const next = new Set(current);
      if (!next.delete(item.id)) next.add(item.id);
      return next;
    });
  }
  // uis:end

  /** Lo que se proyecta dentro del componente de una variante (el texto de un popover o de un separador), una sola vez por variante. */
  private readonly projected = new Map<string, Node[][]>();

  contentOf(entry: UiComponentEntry, item: UiVariant): Node[][] {
    const key = `${entry.id}/${item.id}`;
    let nodes = this.projected.get(key);
    if (!nodes) {
      if (entry.id === 'popover') {
        const text = document.createElement('p');
        text.className = 'w-48 p-3 text-caption-1-regular text-(--app-text-color)';
        text.textContent = item.text ?? '';
        nodes = [[], item.text ? [text] : []];
      } else {
        nodes = [item.text ? [document.createTextNode(item.text)] : []];
      }
      this.projected.set(key, nodes);
    }
    return nodes;
  }

  /** Las propiedades de lo que se muestra: las de la variante elegida y las de los interruptores que cambiaron. */
  private propsOf(entry: UiComponentEntry, item: UiVariant = this.selectedOf(entry)): UiProps {
    const extra: Record<string, string | number | boolean> = {};
    for (const option of this.optionsOf(entry, item)) {
      if (!option.prop) continue;
      const on = this.isOptionOn(entry, option);
      if (on === (option.startsOn ?? false)) continue;
      extra[option.prop] = (on ? option.on : option.off) ?? on;
    }
    return { ...entry.baseProps, ...item.props, ...extra };
  }

  /** Las zonas activas: los interruptores que están encendidos. */
  private zonesOf(entry: UiComponentEntry, item: UiVariant = this.selectedOf(entry)): ReadonlySet<string> {
    return new Set(this.optionsOf(entry, item).filter((option) => this.isOptionOn(entry, option)).map((option) => option.id));
  }

  /** El código de la variante elegida (con lo que dicen los interruptores). */
  codeOf(entry: UiComponentEntry): string {
    const item = this.selectedOf(entry);
    return codeOfVariant(entry, item, this.propsOf(entry, item), this.zonesOf(entry, item));
  }

  /** El código de todas las variantes, con el nombre de cada grupo como comentario. */
  allCodeOf(entry: UiComponentEntry): string {
    const comment = (text: string) => (entry.language === 'ts' ? `// ${text}` : `<!-- ${text} -->`);
    return groupsOf(entry)
      .map((group) => [comment(group.name), ...group.variants.map((item) => codeOfVariant(entry, item, this.propsOf(entry, item), this.zonesOf(entry, item)))].join('\n'))
      .join('\n\n');
  }

  // uis:begin(modal|drawer)
  /** Abre el modal o el panel con la variante pedida (y la deja elegida, para que el código la siga). */
  openOverlay(entry: UiComponentEntry, item: UiVariant): void {
    this.choose(entry, item);
    if (entry.id === 'modal') this.modalOpen.set(true);
    else this.drawerOpen.set(true);
  }
  // uis:end

  // uis:begin(toast)
  showToast(item: UiVariant): void {
    this.choose(entryOf('toast'), item);
    const position = item.props['position'] as ToastPosition | undefined;
    const title = String(item.props['title']);
    const message = String(item.props['message']);
    const alerts = this.alertService;
    switch (item.props['method']) {
      case 'showInfo':
        alerts.showInfo(title, message, undefined, undefined, position);
        break;
      case 'showWarning':
        alerts.showWarning(title, message, undefined, undefined, false, position);
        break;
      case 'showError':
        alerts.showError(title, message, undefined, undefined, position);
        break;
      case 'showSecondary':
        alerts.showSecondary(title, message, undefined, undefined, position);
        break;
      case 'showContrast':
        alerts.showContrast(title, message, undefined, undefined, position);
        break;
      case 'showLoading':
        alerts.showLoading(title, message, undefined, undefined, position);
        break;
      default:
        alerts.showSuccess(title, message, undefined, undefined, position);
    }
  }
  // uis:end

  // uis:begin(tabs)
  /** Las pestañas de la variante: las de siempre, con iconos, con contador, o muchas para que no quepan. */
  tabsOf(item: UiVariant): readonly SaTab[] {
    switch (item.props['[tabs]']) {
      case 'iconTabs':
        return this.iconTabs;
      case 'countTabs':
        return this.countTabs;
      case 'manyIconTabs':
        return this.manyIconTabs;
      case 'manyCountTabs':
        return this.manyCountTabs;
      default:
        return this.tabs;
    }
  }
  // uis:end
}
