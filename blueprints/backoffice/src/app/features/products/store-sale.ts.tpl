import { ChangeDetectionStrategy, Component, computed, inject, input, linkedSignal, output, signal, untracked } from '@angular/core';

import { OrdersService } from '@shared/orders/orders.service';
import type { AdminProduct } from '@shared/products/products.service';
import { SaButton, SaInput, SaModal, SaSelect } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';
import { CURRENCY_SYMBOL, formatPrice } from '@shared/utils/format-price';
import { FormsModule } from '@angular/forms';

/** Registrar un producto que se vendió en persona: descuenta inventario y cuenta como venta, sin correos ni comprobante. */
@Component({
  selector: '__PREFIX__-store-sale',
  imports: [FormsModule, SaButton, SaInput, SaModal, SaSelect],
  template: `
    <sa-modal [visible]="!!product()" (visibleChange)="$event || closed.emit()" title="Vender en tienda" titleIcon="ShoppingBag" [draggable]="false" [showFooter]="true" width="min(28rem, calc(100vw - 2rem))">
      @if (product(); as item) {
        <form id="store-sale-form" class="flex min-w-0 flex-col gap-4" novalidate (submit)="sell($event)">
          <p class="text-caption-1-regular text-(--app-text-muted)"><strong class="text-(--app-text-color)">{{ item.name }}</strong> · quedan {{ available() }} en variante {{ size() }}</p>
          @if (sizes().length > 1) {
            <sa-select name="saleSize" label="Variante" variant="on" [options]="sizes()" optionLabel="size" optionValue="size" [searchable]="false" [ngModel]="size()" (ngModelChange)="size.set($event)" [ngModelOptions]="{ standalone: true }" />
          }
          <div class="flex min-w-0 gap-3">
            <sa-input class="w-36" inputId="sale-quantity" label="Cantidad" type="number" variant="on" [value]="quantity()" (valueChange)="quantity.set($event + '')" />
            <sa-input class="min-w-0 flex-1" inputId="sale-price" [label]="'Precio cobrado por unidad (' + currency + ')'" type="number" variant="on" [value]="price()" (valueChange)="price.set($event + '')" />
          </div>
          <p class="text-body-2-bold text-(--app-text-color)">Total {{ total() }}</p>
          @if (error()) {
            <p class="text-caption-1-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
          }
        </form>
      }
      <div modal-footer class="flex items-center justify-end gap-2">
        <sa-button size="small" variant="outlined" icon="X" label="Cancelar" [disabled]="saving()" (onClick)="closed.emit()" />
        <sa-button size="small" type="submit" form="store-sale-form" icon="Check" label="Registrar venta" [loading]="saving()" />
      </div>
    </sa-modal>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreSale {
  protected readonly currency = CURRENCY_SYMBOL;
  private readonly orders = inject(OrdersService);
  private readonly alerts = inject(AlertService);
  readonly product = input<AdminProduct | null>(null);
  readonly closed = output<void>();
  /** Se registró: hay que volver a leer las existencias. */
  readonly sold = output<void>();
  /** No se pudo registrar: lo que se ve de las existencias puede estar viejo. */
  readonly outdated = output<void>();

  /** Releer el producto no borra lo escrito; cambiar de producto, sí. */
  private readonly productId = computed(() => this.product()?.id);

  protected readonly sizes = computed(() => [...(this.product()?.sizes.filter((entry) => entry.stock > 0) ?? [])]);
  protected readonly size = linkedSignal<{ readonly id: string | undefined; readonly sizes: readonly { readonly size: string }[] }, string>({
    source: () => ({ id: this.productId(), sizes: this.sizes() }),
    computation: ({ id, sizes }, previous) => (previous && previous.source.id === id && sizes.some((entry) => entry.size === previous.value) ? previous.value : (sizes[0]?.size ?? '')),
  });
  protected readonly available = computed(() => this.sizes().find((entry) => entry.size === this.size())?.stock ?? 0);
  protected readonly quantity = linkedSignal({ source: () => `${this.productId()}/${this.size()}`, computation: () => '1' });
  /** Viene el precio de la tienda; se cambia si hubo rebaja. */
  protected readonly price = linkedSignal({ source: this.productId, computation: () => String(untracked(this.product)?.price ?? '') });
  protected readonly saving = signal(false);
  protected readonly error = linkedSignal({ source: this.productId, computation: () => '' });
  protected readonly total = computed(() => formatPrice((Number(this.quantity()) || 0) * (Number(this.price()) || 0)));

  protected async sell(event: Event): Promise<void> {
    event.preventDefault();
    const item = this.product();
    const quantity = Number(this.quantity());
    const price = Number(this.price());
    if (!item || this.saving()) return;
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > this.available()) return this.error.set(`La cantidad va de 1 a ${this.available()}.`);
    if (!(price > 0) || price > 1_000_000) return this.error.set('Escribe el precio que cobraste.');
    this.saving.set(true);
    this.error.set('');
    try {
      const sale = await this.orders.sell(item.id, this.size(), quantity, price);
      this.alerts.showSuccess('Venta registrada', `${item.name} · pedido #${sale.number}`);
      this.sold.emit();
      this.closed.emit();
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo registrar la venta.');
      this.outdated.emit();
    } finally {
      this.saving.set(false);
    }
  }
}
