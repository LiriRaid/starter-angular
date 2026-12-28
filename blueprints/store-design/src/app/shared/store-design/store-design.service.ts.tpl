import { MAX_PAGES, MAX_PAGE_DESCRIPTION, PAGE_SLUG, RESERVED_PAGE_SLUGS, STORE_APP_SLUGS, pageDescriptionLength, pageSections, sanitizePageDescription, type StorePage } from './store-pages';
import { DOCUMENT, DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { DesignPreferencesService, type DesignDocumentPart } from '@core/design-preferences/design-preferences.service';
import { StorePaletteService } from './store-palette.service';
import { FOOTER_LINK_FIELDS, MAX_SECTIONS, createSection, withCurrentRoutes, sanitizeStoreDesign, sectionType, isTemporaryImage, withoutTemporaryImages, type ImageFocus, type SectionItem, type SectionSettings, type SectionTypeId, type SizeRole, type StoreDesign, type StoreSection } from './store-design';
import { followSystemMode, resolveStoreMode, switchModeInstantly, type SectionColorRole, type StoreColorRef, type StoreLook, type StoreMode, type StorePart, type StoreTheme } from './store-theme';

const EMPTY: StoreDesign = sanitizeStoreDesign(undefined);

const newId = (): string => (globalThis.crypto?.randomUUID?.() ?? `s${Date.now().toString(36)}${Math.random().toString(36).slice(2, 8)}`).replaceAll('.', '');

/** Cuántas acciones se recuerdan para deshacer. */
const HISTORY_LIMIT = 50;
/** Lo que se escribe en un mismo campo dentro de este tiempo cuenta como una sola acción. */
const COALESCE_MS = 1000;

/** Una acción hecha sobre el borrador: cómo estaba antes y cómo se llama. */
interface HistoryStep {
  readonly before: StoreDesign;
  readonly label: string;
  /** Qué se estaba editando; dos acciones seguidas con la misma clave se juntan. */
  readonly key?: string;
  readonly at: number;
}

/** Las páginas en el orden de los enlaces del header; las que no tienen enlace siguen al final, como estaban. */
function orderPagesByLinks(pages: readonly StorePage[], links: readonly SectionItem[]): readonly StorePage[] {
  const rank = new Map<string, number>();
  for (const link of links) {
    const href = String(link['href'] ?? '');
    // Sin query, ancla ni barras de más: `/store/` y `/store?x=1` apuntan a la página `store`; `/` y `#home`, a Inicio.
    const slug = (href.split(/[?#]/)[0] ?? '').replace(/^\/+|\/+$/g, '') || 'home';
    if (!rank.has(slug)) rank.set(slug, rank.size);
  }
  return [...pages].sort((a, b) => (rank.get(a.slug) ?? Number.MAX_SAFE_INTEGER) - (rank.get(b.slug) ?? Number.MAX_SAFE_INTEGER));
}

/** El footer y el anuncio con sus enlaces a `from` apuntando a `to`; el texto es el que se le escribió. */
function relinked(section: StoreSection, from: string, to: string): StoreSection {
  const moved = (href: unknown): string => (href === from ? to : String(href ?? ''));
  const columns = FOOTER_LINK_FIELDS.flatMap((key) => {
    const links = section.settings[key];
    return Array.isArray(links) ? [[key, (links as readonly SectionItem[]).map((link) => ({ ...link, href: moved(link['href']) }))]] : [];
  });
  const messages = section.settings['messages'];
  const announced = Array.isArray(messages) ? { messages: (messages as readonly SectionItem[]).map((entry) => ({ ...entry, linkHref: moved(entry['linkHref']) })) } : {};
  return { ...section, settings: { ...section.settings, ...Object.fromEntries(columns), ...announced } };
}

/** Los dos lados de una sección, cada uno con el de la vecina que toca. */
const OPPOSITE_SIDE = { spaceTop: 'spaceBottom', spaceBottom: 'spaceTop' } as const;
export type SpaceSide = keyof typeof OPPOSITE_SIDE;

/**
 * Las secciones de la portada de la tienda y sus colores mientras se editan. Viven en el mismo documento que las preferencias de
 * diseño, bajo `storeDesign`: "Guardar cambios" las guarda con todo lo demás. Cada cambio del borrador recuerda cómo estaba
 * (hasta 50 acciones; lo escrito en un mismo campo dentro de un segundo cuenta como una): `undo()` vuelve una acción atrás y
 * `redo()` rehace lo deshecho. Ninguno guarda nada, solo cambian lo que se ve. `reset()` es el de fábrica y no lo usa esta pantalla.
 */
@Injectable({ providedIn: 'root' })
export class StoreDesignService implements DesignDocumentPart {
  readonly key = 'storeDesign';
  readonly scope = 'store-appearance';

  private readonly storePalette = inject(StorePaletteService);
  private readonly document = inject(DOCUMENT);
  private readonly draft = signal<StoreDesign>(EMPTY);
  private readonly saved = signal<StoreDesign>(EMPTY);
  private readonly persisted = signal<StoreDesign>(EMPTY);
  /** La imagen que había donde se puso cada foto temporal, por la dirección de la foto: es la que se guarda en su lugar. */
  private readonly replaced = new Map<string, string>();
  private readonly steps = signal<readonly HistoryStep[]>([]);
  private readonly undone = signal<readonly HistoryStep[]>([]);
  /** Hay una acción que deshacer. */
  readonly canUndo = computed(() => this.steps().length > 0);
  /** Hay un deshacer que volver a hacer. */
  readonly canRedo = computed(() => this.undone().length > 0);

  readonly sections = () => this.draft().sections;
  readonly pages = computed(() => this.draft().pages);
  readonly activePageId = signal('home');
  readonly pageSections = computed(() => pageSections(this.draft(), this.activePageId()));

  selectPage(id: string): void {
    if (!this.pages().some((page) => page.id === id)) return;
    this.activePageId.set(id);
    this.openId.set(null);
  }

  savePage(name: string, slug: string, id?: string, description = ''): string | null {
    const title = name.trim();
    const summary = sanitizePageDescription(description);
    if (pageDescriptionLength(description) > MAX_PAGE_DESCRIPTION) return `La descripción para Google admite hasta ${MAX_PAGE_DESCRIPTION} caracteres.`;
    if (!title || title.length > 100 || !PAGE_SLUG.test(slug) || slug.length > 64) return 'Escribe un nombre y una URL válida (solo minúsculas, números y guiones).';
    if (RESERVED_PAGE_SLUGS.includes(slug)) return 'Esa dirección es el nombre de una carpeta de imágenes del sitio: elige otra.';
    if (STORE_APP_SLUGS.includes(slug)) return 'Esa dirección la usa la tienda para la cuenta y los pedidos: elige otra.';
    if (id === 'home' && slug !== 'home') return 'La dirección de Inicio siempre es /home.';
    if (this.pages().some((page) => page.slug === slug && page.id !== id)) return 'Esta dirección ya pertenece a otra página.';
    if (!id && this.pages().length >= MAX_PAGES) return `Puedes crear hasta ${MAX_PAGES} páginas.`;
    if (id && !this.pages().some((page) => page.id === id)) return 'Esta página no existe.';
    const page: StorePage = { id: id ?? newId(), name: title, slug, ...(summary ? { description: summary } : {}) };
    const pages = id ? this.pages().map((previous) => (previous.id === id ? page : previous)) : [...this.pages(), page];
    const previousPage = id ? this.pages().find((item) => item.id === id) : undefined;
    const sections = this.sections().map((section) => {
      if (section.type === 'footer' || section.type === 'announcement') return previousPage ? relinked(section, `/${previousPage.slug}`, `/${page.slug}`) : section;
      if (section.type !== 'header') return section;
      const links = Array.isArray(section.settings['links']) ? section.settings['links'] as readonly SectionItem[] : [];
      const updated = previousPage
        ? links.map((link) => link['href'] === `/${previousPage.slug}`
          ? { ...link, href: `/${page.slug}`, label: page.name }
          : link)
        : [...links, { label: page.name, href: `/${page.slug}` }];
      return { ...section, settings: { ...section.settings, links: updated } };
    });
    this.commit(sanitizeStoreDesign({ ...this.draft(), pages, sections }), id ? 'Editar página' : 'Agregar página');
    this.selectPage(page.id);
    return null;
  }

  reorderPage(order: readonly string[]): void {
    const current = this.pageSections();
    if (order.length !== current.length || new Set(order).size !== current.length || !order.every((id) => current.some((section) => section.id === id))) return;
    const byId = new Map(current.map((section) => [section.id, section]));
    let index = 0;
    this.write(this.sections().map((section) => (byId.has(section.id) ? byId.get(order[index++]!)! : section)), 'Reordenar secciones');
  }
  readonly theme = () => this.draft().theme;
  /** El modo que se elige ver; sin elegir, el modo con el que abre la tienda (`system`: el de este navegador). */
  private readonly chosenMode = signal<StoreMode | null>(null);
  private readonly systemMode = signal<StoreMode>('light');
  readonly mode = computed<StoreMode>(() => this.chosenMode() ?? resolveStoreMode(this.theme().defaultMode, this.systemMode()));
  /** Con qué se pinta la vista previa: los colores elegidos, el modo que se mira y la paleta de ahora. */
  readonly look = computed<StoreLook>(() => ({
    theme: this.theme(),
    mode: this.mode(),
    palette: this.storePalette.colors(),
    defaultControlAccent: this.storePalette.offeredColors().primary[0]?.swatch,
  }));
  /** La portada llegó a su límite: no se agrega ni se duplica nada, para no perder la última sección. */
  readonly isFull = computed(() => this.sections().length >= MAX_SECTIONS);
  /** La sección abierta en su tarjeta; una a la vez. */
  readonly openId = signal<string | null>(null);

  constructor() {
    inject(DesignPreferencesService).register(this);
    const system = followSystemMode(this.document.defaultView, (mode) => switchModeInstantly(this.document.documentElement, () => this.systemMode.set(mode)));
    this.systemMode.set(system.mode);
    inject(DestroyRef).onDestroy(system.stop);
  }

  load(stored: unknown): void {
    this.saved.set(sanitizeStoreDesign(stored));
    this.persisted.set(this.saved());
    this.draft.set(this.saved());
    this.forgetHistory();
    this.activePageId.set('home');
  }

  /** Lo que se guarda: lo que se ve, con la imagen anterior donde hay una foto que aún no está en un almacenamiento. */
  value(): StoreDesign {
    const clean = withoutTemporaryImages(this.draft(), this.replaced);
    const original = new Map(this.persisted().sections.map((section) => [section.id, section]));
    return {
      ...clean,
      sections: clean.sections.map((section, index) => {
        const draft = this.draft().sections[index];
        const saved = original.get(section.id);
        if (!draft || !saved?.framing) return section;
        const temporary = Object.values(draft.settings)
          .flatMap((value) => (Array.isArray(value) ? value.flatMap((item) => Object.values(item)) : [value]))
          .filter(isTemporaryImage);
        const restored: NonNullable<StoreSection['framing']> = Object.fromEntries(
          temporary.flatMap((url) => {
            const previous = this.replaced.get(String(url));
            const focus = previous && saved.framing?.[previous];
            return previous && focus ? [[previous, focus]] : [];
          }),
        );
        return Object.keys(restored).length ? { ...section, framing: { ...section.framing, ...restored } } : section;
      }),
    };
  }

  hasChanges(): boolean {
    return JSON.stringify(this.draft()) !== JSON.stringify(this.saved());
  }

  markSaved(): void {
    this.persisted.set(this.value());
    this.saved.set(this.draft());
  }

  reset(): void {
    this.draft.set(EMPTY);
    this.forgetHistory();
    this.activePageId.set('home');
    this.openId.set(null);
    this.chosenMode.set(null);
  }

  /** La sección que ya hay de un tipo que solo admite una (`pinned`), o ninguna. */
  pinnedOf(type: SectionTypeId): StoreSection | undefined {
    return sectionType(type)?.pinned ? this.sections().find((section) => section.type === type) : undefined;
  }

  /** Agrega una sección al final y la abre; de un tipo que solo admite una, abre la que ya hay. En el límite no agrega nada. */
  add(type: SectionTypeId): StoreSection | undefined {
    const existing = this.pinnedOf(type);
    if (existing) {
      this.openId.set(existing.id);
      return existing;
    }
    if (this.isFull()) return undefined;
    const created = createSection(type, newId());
    const section = this.placed(created);
    this.write([...this.sections(), section], 'Agregar sección');
    this.openId.set(section.id);
    return section;
  }

  /** La sección nueva como entra al diseño: el header con las páginas, el footer con la marca del header y las demás en la página que se ve. */
  private placed(created: StoreSection): StoreSection {
    if (created.type === 'header') return { ...created, settings: { ...created.settings, links: this.pages().map((page) => ({ label: page.name, href: `/${page.slug}` })) } };
    const linked = { ...created, settings: withCurrentRoutes(created.settings, this.pages()) };
    if (created.type === 'footer') {
      const header = this.sections().find((section) => section.type === 'header')?.settings;
      return header ? { ...linked, settings: { ...linked.settings, brand: header['brand']!, logoUrl: header['logoUrl']! } } : linked;
    }
    const block = created.type === 'announcement' ? linked : created;
    return this.activePageId() === 'home' ? block : { ...block, pageId: this.activePageId() };
  }

  duplicate(id: string): StoreSection | undefined {
    const index = this.sections().findIndex((section) => section.id === id);
    const original = this.sections()[index];
    if (!original) throw new Error(`No section "${id}".`);
    if (this.pinnedOf(original.type)) return original;
    if (this.isFull()) return undefined;
    const copy: StoreSection = { ...structuredClone(original), id: newId() };
    const next = [...this.sections()];
    next.splice(index + 1, 0, copy);
    this.write(next, 'Duplicar sección');
    return copy;
  }

  /** Si la sección queda separada por ese lado. La separación entre dos es una sola: la quita cualquiera de las dos. */
  spaced(id: string, side: SpaceSide): boolean {
    const own = this.sections().find((section) => section.id === id)?.settings[side] !== false;
    const other = this.neighbor(id, side);
    return own && !(other?.settings['width'] === 'full' && other.settings[OPPOSITE_SIDE[side]] === false);
  }

  /** Pone o quita la separación por ese lado, en la sección y en la vecina que la comparte: las dos dicen lo mismo. */
  setSpace(id: string, side: SpaceSide, spaced: boolean): void {
    const other = this.neighbor(id, side)?.id;
    this.write(
      this.sections().map((section) => {
        if (section.id === id) return { ...section, settings: { ...section.settings, [side]: spaced } };
        if (section.id === other) return { ...section, settings: { ...section.settings, [OPPOSITE_SIDE[side]]: spaced } };
        return section;
      }),
      'Editar sección',
    );
  }

  /** La sección que se ve pegada a esta por ese lado; el header y el footer no eligen separación. */
  private neighbor(id: string, side: SpaceSide): StoreSection | undefined {
    const shown = this.pageSections().filter((section) => section.visible);
    const index = shown.findIndex((section) => section.id === id);
    const other = index < 0 ? undefined : shown[index + (side === 'spaceTop' ? -1 : 1)];
    return other && !sectionType(other.type)?.pinned ? other : undefined;
  }

  remove(id: string): void {
    this.write(this.sections().filter((section) => section.id !== id), 'Eliminar sección');
    if (this.openId() === id) this.openId.set(null);
  }

  toggleVisible(id: string): void {
    this.write(this.sections().map((section) => (section.id === id ? { ...section, visible: !section.visible } : section)), 'Mostrar u ocultar sección');
  }

  /** El orden nuevo, por ids; uno que no tiene las mismas secciones no cambia nada. */
  reorder(order: readonly string[]): void {
    const byId = new Map(this.sections().map((section) => [section.id, section]));
    if (order.length !== byId.size || !order.every((id) => byId.has(id))) return;
    this.write(order.map((id) => byId.get(id) as StoreSection), 'Reordenar secciones');
  }

  update(id: string, patch: SectionSettings): void {
    const before = this.sections().find((section) => section.id === id)?.settings ?? {};
    for (const [key, value] of Object.entries(patch)) {
      if (!Array.isArray(value)) this.rememberReplaced(value, before[key]);
      else {
        const items = (Array.isArray(before[key]) ? before[key] : []) as readonly SectionItem[];
        (value as readonly SectionItem[]).forEach((item, index) => Object.keys(item).forEach((itemKey) => this.rememberReplaced(item[itemKey], items[index]?.[itemKey])));
      }
    }
    const sections = this.sections().map((section) => (section.id === id ? { ...section, settings: { ...section.settings, ...patch } } : section));
    // Las páginas se ordenan como los enlaces del header: así el desplegable de páginas, los destinos y la vista previa coinciden.
    const links = Array.isArray(patch['links']) && this.sections().some((section) => section.id === id && section.type === 'header') ? (patch['links'] as readonly SectionItem[]) : null;
    this.write(sections, 'Editar sección', `update:${id}:${Object.keys(patch).sort().join(',')}`, links ? orderPagesByLinks(this.pages(), links) : undefined);
  }

  /** La vista previa pasa al otro modo en un solo frame, como la tienda. */
  showMode(mode: StoreMode): void {
    switchModeInstantly(this.document.documentElement, () => this.chosenMode.set(mode));
  }

  setTheme(patch: Partial<Pick<StoreTheme, 'defaultMode' | 'visitorSwitch'>>): void {
    if ('defaultMode' in patch) this.chosenMode.set(null);
    this.writeTheme({ ...this.theme(), ...patch }, 'Cambiar el tema de la tienda', 'theme');
  }

  /** El color de una parte de la tienda en un modo; sin color, el de fábrica. */
  setPartColor(mode: StoreMode, part: StorePart, color: StoreColorRef | undefined): void {
    this.writeTheme({ ...this.theme(), [mode]: { ...this.theme()[mode], [part]: color } }, 'Cambiar un color de la tienda', `partColor:${mode}:${part}`);
  }

  /** El tamaño de un rol de una sección (un token de tipografía o un tamaño de `sa-button`). */
  /** En móvil, sin tamaño (`''`) es automático: se quita y vuelve a salir del de escritorio. */
  setSectionSize(id: string, role: SizeRole, size: string, device: 'desktop' | 'mobile' = 'desktop'): void {
    const sized = (section: StoreSection): StoreSection => {
      if (device === 'desktop') return { ...section, sizes: { ...section.sizes, [role]: size } };
      const chosen = Object.fromEntries(Object.entries({ ...section.mobileSizes, [role]: size }).filter(([, value]) => value));
      return { ...section, mobileSizes: chosen };
    };
    this.write(this.sections().map((section) => (section.id === id ? sized(section) : section)), 'Cambiar un tamaño', `size:${device}:${id}:${role}`);
  }

  /** El color propio de una sección; sin color, el de la tienda. */
  setSectionColor(id: string, key: SectionColorRole, color: StoreColorRef | undefined): void {
    this.write(this.sections().map((section) => (section.id === id ? { ...section, colors: { ...section.colors, [key]: color } } : section)), 'Cambiar un color de la sección', `color:${id}:${key}`);
  }

  /** Cuánto se ve el color de una sección, de 10 a 100 %; 100 % es el original y no se guarda. */
  setSectionIntensity(id: string, key: SectionColorRole, percent: number): void {
    this.write(this.sections().map((section) => (section.id === id ? { ...section, colors: { ...section.colors, intensity: { ...section.colors?.intensity, [key]: percent } } } : section)), 'Cambiar la intensidad de un color', `intensity:${id}:${key}`);
  }

  /** Conserva un punto focal por imagen y dispositivo dentro del borrador. */
  setImageFocus(id: string, image: string, device: 'desktop' | 'mobile', focus: ImageFocus): void {
    this.write(
      this.sections().map((section) =>
        section.id === id
          ? {
              ...section,
              framing: {
                ...section.framing,
                [image]: { ...section.framing?.[image], [device]: focus },
              },
            }
          : section,
      ),
      'Ajustar el encuadre de una imagen',
      `focus:${id}:${image}:${device}`,
    );
  }

  toggleOpen(id: string): void {
    this.openId.update((open) => (open === id ? null : id));
  }

  /** Anota qué imagen reemplaza una foto temporal nueva; si reemplaza a otra temporal, la de antes de esa. */
  private rememberReplaced(photo: unknown, previous: unknown): void {
    if (typeof photo !== 'string' || !isTemporaryImage(photo) || this.replaced.has(photo)) return;
    const image = typeof previous === 'string' ? previous : '';
    this.replaced.set(photo, isTemporaryImage(image) ? (this.replaced.get(image) ?? '') : image);
  }

  /** Todo lo que entra pasa por el contrato: lo que se ve es lo que se guarda y lo que dibuja la tienda. */
  private write(sections: readonly StoreSection[], label: string, key?: string, pages: readonly StorePage[] = this.pages()): void {
    this.commit(sanitizeStoreDesign({ sections, theme: this.theme(), pages }), label, key);
  }

  private writeTheme(theme: StoreTheme, label: string, key?: string): void {
    this.commit(sanitizeStoreDesign({ sections: this.sections(), theme, pages: this.pages() }), label, key);
  }

  /** Cambia el borrador y recuerda cómo estaba. Lo que no cambia nada no cuenta; lo que se escribe en el mismo campo seguido, tampoco por separado. */
  private commit(next: StoreDesign, label: string, key?: string): void {
    const before = this.draft();
    if (JSON.stringify(next) === JSON.stringify(before)) return;
    const now = Date.now();
    const last = this.steps().at(-1);
    const merge = key !== undefined && last?.key === key && now - last.at <= COALESCE_MS;
    this.steps.update((steps) => (merge ? [...steps.slice(0, -1), { ...last, at: now }] : [...steps, { before, label, key, at: now }].slice(-HISTORY_LIMIT)));
    this.undone.set([]);
    this.draft.set(next);
  }

  /** Deshace la última acción y devuelve su nombre; sin acciones, `null`. Solo toca el borrador: nada se guarda. */
  undo(): string | null {
    const step = this.steps().at(-1);
    if (!step) return null;
    this.steps.update((steps) => steps.slice(0, -1));
    this.undone.update((undone) => [...undone, { ...step, before: this.draft() }]);
    this.restore(step.before);
    return step.label;
  }

  /** Vuelve a hacer lo último que se deshizo y devuelve su nombre; si no hay nada, `null`. */
  redo(): string | null {
    const step = this.undone().at(-1);
    if (!step) return null;
    this.undone.update((undone) => undone.slice(0, -1));
    this.steps.update((steps) => [...steps, { ...step, before: this.draft() }].slice(-HISTORY_LIMIT));
    this.restore(step.before);
    return step.label;
  }

  private restore(design: StoreDesign): void {
    this.draft.set(design);
    if (!design.pages.some((page) => page.id === this.activePageId())) this.activePageId.set('home');
    const open = this.openId();
    if (open && !design.sections.some((section) => section.id === open)) this.openId.set(null);
  }

  private forgetHistory(): void {
    this.steps.set([]);
    this.undone.set([]);
  }
}
