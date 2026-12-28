import { ChangeDetectionStrategy, Component, ViewEncapsulation, computed, input, output, inject } from '@angular/core';

import { SaButton, SaIcon } from '@shared/components';
import { formatStorePrice } from './section-content';
import { STORE_IMAGE } from './store-image';
import { SaTooltip } from '../components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '../components/sa-button/sa-native-button';

/** Una línea del carrito como se dibuja. */
export interface StoreCartItem {
  readonly id: string;
  readonly size: string;
  readonly quantity: number;
  readonly name: string;
  readonly image: string;
  readonly price: number;
  readonly stock: number;
  /** Por qué no se puede pedir como está; vacío si se puede. */
  readonly problem: string;
}

/**
 * El contenido del panel del carrito. Solo dibuja y avisa: la tienda lo mete en su diálogo con el carrito del visitante y
 * la vista previa del backoffice lo enseña vacío.
 */
@Component({
  selector: '__PREFIX__-store-cart-panel',
  imports: [SaNativeButton, SaButton, SaIcon, SaTooltip],
  template: `
    <div class="store-cart">
      <header class="store-cart-header">
        <h2 id="cart-title" class="store-heading text-caption-2-regular">Tu carrito</h2>
        <button sa-button type="button" class="store-cart-icon" aria-label="Cerrar el carrito" (click)="closed.emit()" saTooltip="Cerrar el carrito"><sa-icon name="X" size="18" /></button>
      </header>

      <div class="store-cart-body">
        @if (empty()) {
          <p class="store-cart-muted">Tu carrito está vacío.</p>
        } @else if (failed()) {
          <p role="alert">No pudimos leer los productos.</p>
          <button sa-button type="button" class="store-cart-link" (click)="retry.emit()">Reintentar</button>
        } @else if (loading()) {
          <p role="status" class="store-cart-muted">Cargando…</p>
        } @else {
          <ul class="cart-lines">
            @for (item of items(); track item.id) {
              <li class="cart-line">
                @if (item.image) {
                  <img [src]="sized(item.image, 160)" alt="" width="64" height="80" />
                }
                <div class="store-cart-info">
                  <strong>{{ item.name }}</strong>
                  <span class="store-cart-muted">Variante {{ item.size }} · {{ price(item.price) }}</span>
                  @if (item.problem) {
                    <span class="store-cart-problem">{{ item.problem }}</span>
                  }
                  <div class="store-cart-quantity">
                    <button sa-button type="button" class="store-cart-icon" aria-label="Una menos" (click)="quantityChange.emit({ id: item.id, quantity: item.quantity - 1 })">−</button>
                    <span aria-live="polite">{{ item.quantity }}</span>
                    <button sa-button type="button" class="store-cart-icon" aria-label="Una más" [disabled]="item.quantity >= item.stock" (click)="quantityChange.emit({ id: item.id, quantity: item.quantity + 1 })">+</button>
                    <button sa-button type="button" class="store-cart-link" (click)="removed.emit(item.id)">Quitar</button>
                  </div>
                </div>
              </li>
            }
          </ul>
        }
      </div>

      @if (!empty() && !loading() && !failed()) {
        <footer class="store-cart-footer">
          <p class="store-cart-total"><span>Total</span><strong>{{ price(total()) }}</strong></p>
          <p class="store-cart-muted">El envío se cobra aparte.</p>
          @if (blocked()) {
            <p class="store-cart-problem" role="status">Quita lo agotado o baja las unidades para continuar.</p>
          }
          <sa-button label="Continuar" styleClass="store-button w-full" [disabled]="blocked()" (onClick)="checkout.emit()" />
        </footer>
      }
    </div>
  `,
  styles: `
    __PREFIX__-store-cart-panel {
      display: block;
      height: 100%;
    }

    .store-cart {
      display: flex;
      height: 100%;
      flex-direction: column;
      color: var(--store-text);
      background: var(--store-bg);
    }

    .store-cart-header,
    .store-cart-footer {
      display: flex;
      padding: 1rem 1.25rem;
    }

    .store-cart-header {
      align-items: center;
      justify-content: space-between;
      border-bottom: 1px solid var(--store-border);
    }

    .store-cart-footer {
      flex-direction: column;
      gap: 0.5rem;
      border-top: 1px solid var(--store-border);
    }

    .store-cart-body {
      flex: 1;
      overflow-y: auto;
      padding: 1rem 1.25rem;
    }

    .store-cart .cart-lines {
      display: flex;
      flex-direction: column;
      gap: 1rem;
    }

    .store-cart .cart-line {
      display: flex;
      gap: 0.75rem;
    }

    .store-cart .cart-line img {
      width: 4rem;
      height: 5rem;
      border-radius: 0.5rem;
      object-fit: cover;
    }

    .store-cart-info {
      display: flex;
      min-width: 0;
      flex: 1;
      flex-direction: column;
      gap: 0.25rem;
    }

    .store-cart-quantity {
      display: flex;
      align-items: center;
      gap: 0.5rem;
    }

    .store-cart-icon {
      display: inline-grid;
      width: 2.25rem;
      height: 2.25rem;
      place-items: center;
      border: 1px solid var(--store-border);
      border-radius: 999px;
    }

    .store-cart-icon:disabled {
      opacity: 0.4;
    }

    .store-cart-link {
      margin-left: auto;
      padding: 0.25rem;
      color: var(--store-muted);
      text-decoration: underline;
    }

    .store-cart-icon:focus-visible,
    .store-cart-link:focus-visible {
      outline: 2px solid var(--store-control-border);
      outline-offset: 2px;
    }

    .store-cart-muted {
      color: var(--store-muted);
    }

    .store-cart-problem {
      font-weight: 600;
    }

    .store-cart-total {
      display: flex;
      justify-content: space-between;
    }
  `,
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCartPanel {
  protected readonly sized = inject(STORE_IMAGE);
  readonly items = input<readonly StoreCartItem[]>([]);
  readonly total = input(0);
  readonly empty = input(true);
  readonly loading = input(false);
  readonly failed = input(false);
  readonly closed = output<void>();
  readonly quantityChange = output<{ readonly id: string; readonly quantity: number }>();
  readonly removed = output<string>();
  readonly retry = output<void>();
  readonly checkout = output<void>();

  /** Alguna línea no se puede pedir como está. */
  protected readonly blocked = computed(() => this.items().some((item) => item.problem));
  protected readonly price = formatStorePrice;
}
