import { Injectable, computed, inject, signal } from '@angular/core';
import { DesignPreferencesService, type DesignDocumentPart } from '@core/design-preferences/design-preferences.service';
import { MAX_SECTIONS, createSection, sanitizeStoreDesign, sectionType, type SectionSettings, type SectionTypeId, type StoreDesign, type StoreSection } from './store-design';

const EMPTY: StoreDesign = sanitizeStoreDesign(undefined);

const newId = (): string => (globalThis.crypto?.randomUUID?.() ?? `s${Date.now().toString(36)}${Math.random().toString(36).slice(2, 8)}`).replaceAll('.', '');

/**
 * Las secciones de la portada de la tienda mientras se editan. Viven en el mismo documento que las preferencias de
 * diseño, bajo `storeDesign`: "Guardar cambios" las guarda con todo lo demás y el "Restablecer" de su pestaña las vacía.
 */
@Injectable({ providedIn: 'root' })
export class StoreDesignService implements DesignDocumentPart {
  readonly key = 'storeDesign';
  readonly scope = 'store-appearance';

  private readonly draft = signal<StoreDesign>(EMPTY);
  private saved: StoreDesign = EMPTY;

  readonly sections = () => this.draft().sections;
  /** La portada llegó a su límite: no se agrega ni se duplica nada, para no perder la última sección. */
  readonly isFull = computed(() => this.sections().length >= MAX_SECTIONS);
  /** La sección abierta en su tarjeta; una a la vez. */
  readonly openId = signal<string | null>(null);

  constructor() {
    inject(DesignPreferencesService).register(this);
  }

  load(stored: unknown): void {
    this.saved = sanitizeStoreDesign(stored);
    this.draft.set(this.saved);
  }

  value(): StoreDesign {
    return this.draft();
  }

  hasChanges(): boolean {
    return JSON.stringify(this.draft()) !== JSON.stringify(this.saved);
  }

  markSaved(): void {
    this.saved = this.draft();
  }

  reset(): void {
    this.draft.set(EMPTY);
    this.openId.set(null);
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
    this.write(this.sections().map((section) => (section.id === id ? { ...section, settings: { ...section.settings, ...patch } } : section)));
  }

  toggleOpen(id: string): void {
    this.openId.update((open) => (open === id ? null : id));
  }

  /** Todo lo que entra pasa por el contrato: lo que se ve es lo que se guarda y lo que dibuja la tienda. */
  private write(sections: readonly StoreSection[]): void {
    this.draft.set(sanitizeStoreDesign({ sections }));
  }
}
