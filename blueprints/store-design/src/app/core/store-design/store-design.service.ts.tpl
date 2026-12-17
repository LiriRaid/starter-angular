import { Injectable, inject, signal } from '@angular/core';
import { DesignPreferencesService, type DesignDocumentPart } from '@core/design-preferences/design-preferences.service';
import { createSection, sanitizeStoreDesign, type SectionSettings, type SectionTypeId, type StoreDesign, type StoreSection } from './store-design';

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

  add(type: SectionTypeId): StoreSection {
    const section = createSection(type, newId());
    this.write([...this.sections(), section]);
    this.openId.set(section.id);
    return section;
  }

  duplicate(id: string): StoreSection {
    const index = this.sections().findIndex((section) => section.id === id);
    const original = this.sections()[index];
    if (!original) throw new Error(`No section "${id}".`);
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
