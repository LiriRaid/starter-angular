import { ChangeDetectionStrategy, Component, computed, effect, inject, input, output, signal, untracked } from '@angular/core';

import { SaButton } from '../../components/sa-button/sa-button';
import { SaIcon } from '../../components/sa-icon/sa-icon';
import { SaSkeletonRegion } from '../../components/sa-skeleton-region/sa-skeleton-region';
import { AlertService } from '../../services/alert.service';
import { STORE_ACCOUNT, type DeliveryDetails, type SavedAddress } from './account-port';
import { DeliveryFields, EMPTY_DELIVERY, deliveryProblem, dialedPhone, trimmedDelivery, type DeliveryField } from './delivery-fields';
import { SaTooltip } from '../../components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '../../components/sa-button/sa-native-button';

const LIMIT = 10;

/**
 * Las direcciones de entrega de quien entró: agregar, editar, borrar y marcar la predeterminada con la estrella. Con
 * `pick` (al confirmar un pedido) además se elige a cuál va.
 */
@Component({
  selector: '__PREFIX__-address-book',
  imports: [SaNativeButton, DeliveryFields, SaButton, SaIcon, SaSkeletonRegion, SaTooltip],
  templateUrl: './store-address-book.html',
  styleUrls: ['./store-buttons.css', './store-address-book.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AddressBook {
  private readonly account = inject(STORE_ACCOUNT);
  private readonly alerts = inject(AlertService);
  /** Cuántas anunció el API: tantas tarjetas se dibujan mientras llegan. Sin saberlo, ninguna. */
  readonly expected = input<number | null>(null);
  /** El nombre de la cuenta, para no pedirlo otra vez. */
  readonly accountName = input('');
  readonly pick = input(false);
  /** El nombre de la predeterminada, al leerlas y al cambiarla. */
  readonly named = output<string>();

  /** `undefined` mientras se leen. */
  protected readonly list = signal<readonly SavedAddress[] | undefined>(undefined);
  protected readonly editing = signal<string | null>(null);
  protected readonly removing = signal('');
  protected readonly details = signal<DeliveryDetails>(EMPTY_DELIVERY);
  private readonly picked = signal('');
  protected readonly busy = signal(false);
  protected readonly failed = signal(false);
  protected readonly error = signal('');
  protected readonly placeholders = computed(() => Array.from({ length: this.expected() ?? 0 }, (_, index) => index));
  protected readonly room = computed(() => (this.list()?.length ?? 0) < LIMIT);
  /** A dónde va el pedido: la elegida o, sin elegir, la predeterminada. */
  protected readonly chosen = computed(() => {
    const list = this.list() ?? [];
    return list.find((address) => address.id === this.picked()) ?? list.find((address) => address.isDefault) ?? list[0] ?? null;
  });
  protected readonly dialed = dialedPhone;
  /** El nombre de la cuenta solo se fija si sirve para una entrega. */
  private readonly fixedName = computed(() => (this.accountName().trim().length >= 2 ? this.accountName() : ''));
  protected readonly locked = computed(() => !!this.fixedName());

  constructor() {
    const started = effect(() => {
      if (!this.account.customer()) return;
      started.destroy();
      untracked(() => void this.read());
    });
  }

  protected async read(): Promise<void> {
    this.failed.set(false);
    try {
      this.show(await this.account.addresses());
      // Al pedir sin ninguna guardada, los campos ya están abiertos.
      if (this.pick() && !this.list()!.length) this.add();
    } catch {
      // Un fallo no es «sin direcciones»: se dice y se puede volver a pedir.
      this.failed.set(true);
    }
  }

  protected add(): void {
    this.details.set({ ...EMPTY_DELIVERY, name: this.fixedName() || this.accountName() });
    this.error.set('');
    this.editing.set('new');
  }

  protected edit(address: SavedAddress): void {
    this.details.set({ ...only(address), name: this.fixedName() || address.name, phone: dialedPhone(address.phone).text });
    this.error.set('');
    this.editing.set(address.id);
  }

  protected cancel(): void {
    this.editing.set(null);
  }

  protected write(field: DeliveryField, value: string): void {
    this.details.update((current) => ({ ...current, [field]: value }));
  }

  /** Elegir otra deja sin guardar la que se estaba editando: el pedido va a la marcada. */
  protected choose(address: SavedAddress): void {
    this.picked.set(address.id);
    this.cancel();
  }

  protected async save(event?: Event): Promise<boolean> {
    event?.preventDefault();
    if (this.busy()) return false;
    const details = trimmedDelivery(this.details());
    const problem = deliveryProblem(details);
    this.error.set(problem);
    if (problem) {
      this.alerts.showWarning('Falta un dato', problem);
      return false;
    }
    const editing = this.editing();
    const before = new Set((this.list() ?? []).map((address) => address.id));
    return this.change(async () => {
      const list = await this.account.saveAddress(details, editing === 'new' ? null : editing);
      this.picked.set(editing && editing !== 'new' ? editing : (list.find((address) => !before.has(address.id))?.id ?? ''));
      return list;
    }, 'Dirección guardada');
  }

  protected async star(address: SavedAddress): Promise<void> {
    if (address.isDefault) return;
    await this.change(() => this.account.setDefaultAddress(address.id), 'Dirección predeterminada');
  }

  protected async remove(address: SavedAddress): Promise<void> {
    await this.change(() => this.account.deleteAddress(address.id), 'Dirección borrada');
    this.removing.set('');
  }

  /** A dónde se entrega el pedido: con los campos abiertos, lo escrito (que queda guardado). `null` si falta algo. */
  async resolve(): Promise<DeliveryDetails | null> {
    if (this.editing() && !(await this.save())) return null;
    const chosen = this.chosen();
    if (!chosen) {
      this.alerts.showWarning('Falta un dato', 'Agrega la dirección de entrega.');
      return null;
    }
    // Un número guardado sin código es del país del negocio: `dialedPhone` le pone el suyo.
    return { ...only(chosen), phone: chosen.phone.startsWith('+') ? chosen.phone : dialedPhone(chosen.phone).text };
  }

  private async change(action: () => Promise<readonly SavedAddress[]>, done: string): Promise<boolean> {
    if (this.busy()) return false;
    this.busy.set(true);
    this.error.set('');
    try {
      this.show(await action());
      this.editing.set(null);
      this.alerts.showSuccess(done, 'Quedan para tus próximos pedidos.');
      return true;
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo completar.');
      this.alerts.showError('No se guardó', this.error());
      return false;
    } finally {
      this.busy.set(false);
    }
  }

  private show(list: readonly SavedAddress[]): void {
    this.list.set(list);
    const main = list.find((address) => address.isDefault);
    if (main) this.named.emit(main.name);
  }
}

/** Solo los datos de entrega: lo que se manda en un pedido. */
const only = ({ name, phone, region, city, address }: DeliveryDetails): DeliveryDetails => ({ name, phone, region, city, address });
