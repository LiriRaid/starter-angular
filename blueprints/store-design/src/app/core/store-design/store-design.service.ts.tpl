import { DOCUMENT, DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { DesignPreferencesService, type DesignDocumentPart } from '@core/design-preferences/design-preferences.service';
import { StorePaletteService } from './store-palette.service';
import { MAX_SECTIONS, createSection, sanitizeStoreDesign, sectionType, isTemporaryImage, withoutTemporaryImages, type ImageFocus, type SectionItem, type SectionSettings, type SectionTypeId, type SizeRole, type StoreDesign, type StoreSection } from './store-design';
import { followSystemMode, resolveStoreMode, switchModeInstantly, type SectionColors, type StoreColorRef, type StoreLook, type StoreMode, type StorePart, type StoreTheme } from './store-theme';

const EMPTY: StoreDesign = sanitizeStoreDesign(undefined);

const newId = (): string => (globalThis.crypto?.randomUUID?.() ?? `s${Date.now().toString(36)}${Math.random().toString(36).slice(2, 8)}`).replaceAll('.', '');

/**
 * Las secciones de la portada de la tienda y sus colores mientras se editan. Viven en el mismo documento que las preferencias de
 * diseño, bajo `storeDesign`: "Guardar cambios" las guarda con todo lo demás y el "Restablecer" de su pestaña las vacía.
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

  readonly sections = () => this.draft().sections;
  readonly theme = () => this.draft().theme;
  /** El modo que se elige ver; sin elegir, el modo con el que abre la tienda (`system`: el de este navegador). */
  private readonly chosenMode = signal<StoreMode | null>(null);
  private readonly systemMode = signal<StoreMode>('light');
  readonly mode = computed<StoreMode>(() => this.chosenMode() ?? resolveStoreMode(this.theme().defaultMode, this.systemMode()));
  /** Con qué se pinta la vista previa: los colores elegidos, el modo que se mira y la paleta de ahora. */
  readonly look = computed<StoreLook>(() => ({ theme: this.theme(), mode: this.mode(), palette: this.storePalette.colors(), defaultControlAccent: this.storePalette.offeredColors().primary[0]?.swatch }));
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
  }

  /** Lo que se guarda: lo que se ve, con la imagen anterior donde hay una foto que aún no está en un almacenamiento. */
  value(): StoreDesign {
    const clean = withoutTemporaryImages(this.draft(), this.replaced);
    const original = new Map(this.persisted().sections.map((section) => [section.id, section]));
    return { ...clean, sections: clean.sections.map((section, index) => {
      const draft = this.draft().sections[index];
      const saved = original.get(section.id);
      if (!draft || !saved?.framing) return section;
      const temporary = Object.values(draft.settings).flatMap((value) => Array.isArray(value) ? value.flatMap((item) => Object.values(item)) : [value]).filter(isTemporaryImage);
      const restored: NonNullable<StoreSection['framing']> = Object.fromEntries(temporary.flatMap((url) => {
        const previous = this.replaced.get(String(url));
        const focus = previous && saved.framing?.[previous];
        return previous && focus ? [[previous, focus]] : [];
      }));
      return Object.keys(restored).length ? { ...section, framing: { ...section.framing, ...restored } } : section;
    }) };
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
    const section = createSection(type, newId());
    this.write([...this.sections(), section]);
    this.openId.set(section.id);
    return section;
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
    this.write(next);
    return copy;
  }

  remove(id: string): void {
    this.write(this.sections().filter((section) => section.id !== id));
    if (this.openId() === id) this.openId.set(null);
  }

  toggleVisible(id: string): void {
    this.write(this.sections().map((section) => (section.id === id ? { ...section, visible: !section.visible } : section)));
  }

  /** El orden nuevo, por ids; uno que no tiene las mismas secciones no cambia nada. */
  reorder(order: readonly string[]): void {
    const byId = new Map(this.sections().map((section) => [section.id, section]));
    if (order.length !== byId.size || !order.every((id) => byId.has(id))) return;
    this.write(order.map((id) => byId.get(id) as StoreSection));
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
    this.write(this.sections().map((section) => (section.id === id ? { ...section, settings: { ...section.settings, ...patch } } : section)));
  }

  /** La vista previa pasa al otro modo en un solo frame, como la tienda. */
  showMode(mode: StoreMode): void {
    switchModeInstantly(this.document.documentElement, () => this.chosenMode.set(mode));
  }

  setTheme(patch: Partial<Pick<StoreTheme, 'defaultMode' | 'visitorSwitch'>>): void {
    if ('defaultMode' in patch) this.chosenMode.set(null);
    this.writeTheme({ ...this.theme(), ...patch });
  }

  /** El color de una parte de la tienda en un modo; sin color, el de fábrica. */
  setPartColor(mode: StoreMode, part: StorePart, color: StoreColorRef | undefined): void {
    this.writeTheme({ ...this.theme(), [mode]: { ...this.theme()[mode], [part]: color } });
  }

  /** El tamaño de un rol de una sección (un token de tipografía o un tamaño de `sa-button`). */
  setSectionSize(id: string, role: SizeRole, size: string): void {
    this.write(this.sections().map((section) => (section.id === id ? { ...section, sizes: { ...section.sizes, [role]: size } } : section)));
  }

  /** El color propio de una sección; sin color, el de la tienda. */
  setSectionColor(id: string, key: keyof SectionColors, color: StoreColorRef | undefined): void {
    this.write(this.sections().map((section) => (section.id === id ? { ...section, colors: { ...section.colors, [key]: color } } : section)));
  }

  /** Conserva un punto focal por imagen y dispositivo dentro del borrador. */
  setImageFocus(id: string, image: string, device: 'desktop' | 'mobile', focus: ImageFocus): void {
    this.write(this.sections().map((section) => section.id === id ? { ...section, framing: { ...section.framing, [image]: { ...section.framing?.[image], [device]: focus } } } : section));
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
  private write(sections: readonly StoreSection[]): void {
    this.draft.set(sanitizeStoreDesign({ sections, theme: this.theme() }));
  }

  private writeTheme(theme: StoreTheme): void {
    this.draft.set(sanitizeStoreDesign({ sections: this.sections(), theme }));
  }
}
