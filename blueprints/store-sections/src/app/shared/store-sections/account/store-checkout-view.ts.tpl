import { ChangeDetectionStrategy, Component, computed, effect, inject, signal, untracked, viewChild } from '@angular/core';

import { SaButton } from '../../components/sa-button/sa-button';
import { AlertService } from '../../services/alert.service';
import { formatStorePrice } from '../section-content';
import { STORE_IMAGE } from '../store-image';
import { STORE_ACCOUNT } from './account-port';
import { AddressBook } from './store-address-book';

/** Confirmar el pedido: a dónde va y lo que se lleva. Las unidades se apartan al confirmar. */
@Component({
  selector: '__PREFIX__-store-checkout-view',
  imports: [AddressBook, SaButton],
  templateUrl: './store-checkout.html',
  styleUrls: ['./store-buttons.css', './store-checkout.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCheckoutView {
  protected readonly account = inject(STORE_ACCOUNT);
  private readonly alerts = inject(AlertService);
  protected readonly sized = inject(STORE_IMAGE);
  protected readonly price = formatStorePrice;
  private readonly book = viewChild(AddressBook);
  protected readonly busy = signal(false);
  protected readonly error = signal('');

  constructor() {
    // El carrito se lee del navegador después de hidratar: las líneas pueden llegar más tarde que la página.
    const filled = computed(() => this.account.cart.count() > 0);
    effect(() => {
      if (filled()) untracked(() => void this.account.cart.refresh());
    });
  }

  protected signIn(): void {
    this.account.rememberReturn('/shopping-cart/checkout');
    this.account.go('/sign-in');
  }

  protected async confirm(): Promise<void> {
    if (this.busy()) return;
    if (!this.account.cart.ready()) return this.warn('Revisa tu carrito antes de confirmar.');
    this.busy.set(true);
    this.error.set('');
    try {
      const details = await this.book()?.resolve();
      if (!details) return;
      const order = await this.account.place(details);
      this.alerts.showSuccess('Pedido confirmado', `Pedido #${order.number}. Sube tu comprobante de pago.`);
      this.account.go('/orders', { order: order.number });
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo confirmar el pedido.');
      this.alerts.showError('No se confirmó el pedido', this.error());
      void this.account.cart.refresh();
    } finally {
      this.busy.set(false);
    }
  }

  private warn(problem: string): void {
    this.error.set(problem);
    this.alerts.showWarning('Falta un dato', problem);
  }
}
