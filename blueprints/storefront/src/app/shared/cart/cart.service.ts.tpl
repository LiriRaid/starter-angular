import { DOCUMENT, Injectable, PLATFORM_ID, afterNextRender, computed, effect, inject, signal } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import { AlertService } from '@shared/services/alert.service';

/** Un producto en el carrito y cuántas unidades lleva. */
export interface CartLine {
  readonly productId: string;
  readonly quantity: number;
}

/** Una línea del carrito es un producto en una variante: las dos cosas van juntas en `productId`. */
export const cartLineId = (productId: string, size: string): string => `${productId}:${size}`;
export const productIdOf = (lineId: string): string => lineId.slice(0, lineId.indexOf(':'));
export function parseCartLine(line: CartLine): { productId: string; size: string; quantity: number } {
  return { productId: productIdOf(line.productId), size: line.productId.slice(line.productId.indexOf(':') + 1), quantity: line.quantity };
}

/** Donde el navegador del visitante guarda su carrito. */
export const CART_STORAGE_KEY = '__PROJECT_NAME__:cart';
const MAX_QUANTITY = 99;
const MAX_LINES = 50;
const MAX_ID_LENGTH = 64;

const isQuantity = (value: unknown): value is number => typeof value === 'number' && Number.isInteger(value) && value > 0;
const isProductId = (value: unknown): value is string => typeof value === 'string' && value.length > 0 && value.length <= MAX_ID_LENGTH;

/** Lo guardado no es de fiar: se queda con las líneas válidas, une las repetidas y respeta los límites. */
function sanitizeLines(stored: unknown): CartLine[] {
  if (!Array.isArray(stored)) return [];
  const merged = new Map<string, number>();
  for (const entry of stored) {
    if (!entry || typeof entry !== 'object') continue;
    const { productId, quantity } = entry as Record<string, unknown>;
    if (!isProductId(productId) || !isQuantity(quantity)) continue;
    if (!merged.has(productId) && merged.size >= MAX_LINES) continue;
    merged.set(productId, Math.min(MAX_QUANTITY, (merged.get(productId) ?? 0) + quantity));
  }
  return [...merged].map(([productId, quantity]) => ({ productId, quantity }));
}

/**
 * El carrito del visitante. Vive en su navegador (`localStorage`) hasta que haya clientes con cuenta; se lee después de
 * hidratar la página, para que lo primero que se pinta sea igual que lo que mandó el servidor, y sigue lo que cambie en otra
 * pestaña. El servidor nunca lo toca.
 */
@Injectable({ providedIn: 'root' })
export class CartService {
  private readonly document = inject(DOCUMENT);
  private readonly alerts = inject(AlertService);
  private readonly onBrowser = isPlatformBrowser(inject(PLATFORM_ID));
  private readonly state = signal<readonly CartLine[]>([]);
  /** Hasta que se lee lo guardado no se escribe nada: lo vacío del primer render no puede borrar el carrito. */
  private restored = false;

  readonly lines = this.state.asReadonly();
  /** El panel del carrito está a la vista. */
  readonly open = signal(false);
  /** Las unidades que lleva en total, que es el número del header. */
  readonly count = computed(() => this.state().reduce((total, line) => total + line.quantity, 0));

  constructor() {
    if (!this.onBrowser) return;
    afterNextRender(() => {
      this.restore(true);
      this.restored = true;
      this.document.defaultView?.addEventListener('storage', (event) => {
        if (event.key === CART_STORAGE_KEY || event.key === null) this.restore(false);
      });
    });
    effect(() => {
      const lines = this.state();
      if (this.restored) this.persist(lines);
    });
  }

  /** Suma unidades de un producto; sin un producto o una cantidad entera mayor que cero, no hace nada. */
  add(productId: string, quantity = 1): void {
    if (!isProductId(productId) || !isQuantity(quantity)) return;
    const current = this.state();
    const existing = current.find((line) => line.productId === productId);
    if (!existing && current.length >= MAX_LINES) {
      this.alerts.showWarning('Tu carrito está lleno', 'Quita algo para agregar otro producto.');
      return;
    }
    if ((existing?.quantity ?? 0) + quantity > MAX_QUANTITY) this.alerts.showWarning('Llegaste al máximo', `Puedes llevar hasta ${MAX_QUANTITY} de cada producto.`);
    else this.alerts.showSuccess('Agregado al carrito', 'Ya está en tu carrito.');
    this.state.set(
      existing
        ? current.map((line) => (line === existing ? { productId, quantity: Math.min(MAX_QUANTITY, line.quantity + quantity) } : line))
        : [...current, { productId, quantity: Math.min(MAX_QUANTITY, quantity) }],
    );
  }

  /** Deja la cantidad de un producto en `quantity`; cero o menos lo saca. */
  setQuantity(productId: string, quantity: number): void {
    if (!Number.isInteger(quantity)) return;
    if (quantity <= 0) {
      this.remove(productId);
      return;
    }
    const capped = Math.min(MAX_QUANTITY, quantity);
    if (quantity > MAX_QUANTITY) this.alerts.showWarning('Llegaste al máximo', `Puedes llevar hasta ${MAX_QUANTITY} de cada producto.`);
    this.state.update((lines) => lines.map((line) => (line.productId === productId ? { productId, quantity: capped } : line)));
  }

  remove(productId: string): void {
    if (this.state().some((line) => line.productId === productId)) this.alerts.showSuccess('Quitado del carrito', 'Ya no está en tu carrito.');
    this.state.update((lines) => lines.filter((line) => line.productId !== productId));
  }

  clear(): void {
    this.state.set([]);
  }

  /**
   * Lee lo guardado. La primera lectura (`join`) lo une a lo que ya se agregó antes de hidratar, para no pisarlo; la de
   * otra pestaña lo reemplaza, porque esa pestaña es la que manda.
   */
  private restore(join: boolean): void {
    try {
      const raw = this.document.defaultView?.localStorage.getItem(CART_STORAGE_KEY);
      const stored: unknown = raw ? JSON.parse(raw) : [];
      this.state.set(sanitizeLines(join ? [...(Array.isArray(stored) ? stored : []), ...this.state()] : stored));
    } catch {
      if (!join) this.state.set([]);
    }
  }

  private persist(lines: readonly CartLine[]): void {
    try {
      this.document.defaultView?.localStorage.setItem(CART_STORAGE_KEY, JSON.stringify(lines));
    } catch {
      // El navegador no deja guardar (modo privado, almacenamiento lleno): el carrito sigue en memoria.
    }
  }
}
