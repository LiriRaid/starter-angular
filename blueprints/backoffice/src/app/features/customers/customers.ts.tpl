import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { FormControl } from '@angular/forms';
import { Router } from '@angular/router';
import { debounceTime } from 'rxjs';

import { CustomersService, type Customer, type CustomerPage, type Subscriber, type SubscriberPage } from '@features/customers/services/customers.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { isFiller } from '@shared/utils/skeleton-rows';
import { SessionService } from '@core/session/session.service';
import { SaAvatar, SaButton, SaInput, SaTable, SaTabs, SaTooltip, type SaTab } from '@shared/components';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { formatPrice } from '@shared/utils/format-price';
import { avatarColor, initials } from '@shared/utils/contact-face';
import { dialedPhone } from '@shared/utils/format-phone-number';

/** Con lo que se mide una fila de la que el API no dio el detalle. */
const SAMPLE_PHONE = '+1 555 000 0000';
const SAMPLE_DATE = Date.parse('2026-01-01T12:00:00Z');

/** Quienes se registraron en la tienda: cómo contactarlos, dónde se les entrega y cuánto han comprado. */
@Component({
  selector: '__PREFIX__-customers',
  imports: [DatePipe, SaAvatar, SaButton, SaInput, SaKpiGrid, SaPageHero, SaTable, SaTabs, SaTooltip],
  template: `
    <section class="flex min-w-0 flex-col gap-5">
      <sa-page-hero eyebrow="Administración" heading="Clientes" description="Quienes crearon su cuenta en la tienda, con sus datos de entrega y lo que han comprado.">
        <sa-kpi-grid [items]="kpis()" [loading]="!data() && !error()" />
      </sa-page-hero>

      <sa-tabs [tabs]="tabs" [active]="view()" (activeChange)="show($event)" ariaLabel="Quiénes" />

      <section class="admin-toolbar flex flex-col gap-3" aria-labelledby="customers-filters">
        <h2 id="customers-filters" class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Control de clientes</h2>
        <sa-input class="w-full" inputId="customer-search" [label]="view() === 'accounts' ? 'Buscar por nombre, correo o teléfono' : 'Buscar por correo'" lucideIcon="Search" variant="on" [value]="search.value ?? ''" (valueChange)="search.setValue($event)" />
      </section>

      @if (problem(); as message) {
        <div class="flex flex-wrap items-center gap-3 text-(--app-error-color)" role="alert">
          <span class="text-caption-1-regular">{{ message }}</span>
          <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="reload()" />
        </div>
      }

      <ng-template #customerCell let-row>
        <div class="flex min-w-0 items-center gap-3">
          <sa-avatar data-sk-dynamic data-sk-box shape="rounded" [size]="40" [imageUrl]="row.photo" [alt]="row.name" [label]="initials(row.name || row.email)" [background]="color(row.name || row.email)" />
          <span class="min-w-0 text-caption-1-semibold wrap-break-word" data-sk-dynamic>{{ row.name || 'Sin nombre' }}</span>
        </div>
      </ng-template>
      <ng-template #emailCell let-row><span data-sk-dynamic>{{ row.email }}</span></ng-template>
      <ng-template #phoneCell let-row>
        <span class="inline-flex items-center gap-1.5 whitespace-nowrap" data-sk-dynamic>
          @if (row.phone) {
            <svg class="h-3.5 w-5 shrink-0 rounded-xs" aria-hidden="true"><use [attr.href]="'assets/flags-sprite.svg#fi-' + dialed(row.phone).iso2" /></svg>{{ row.phoneText || dialed(row.phone).text }}
          } @else {
            —
          }
        </span>
      </ng-template>
      <ng-template #cityCell let-row><span data-sk-dynamic>{{ place(row) || '—' }}</span></ng-template>
      <ng-template #ordersCell let-row><span data-sk-dynamic>{{ row.orders }}</span></ng-template>
      <ng-template #spentCell let-row><span data-sk-dynamic>{{ price(row.spent) }}</span></ng-template>
      <ng-template #sinceCell let-row><span data-sk-dynamic>{{ row.since | date: 'd/M/y' }}</span></ng-template>
      <ng-template #actionsCell let-row>
        <div class="flex items-center justify-center gap-2">
          <span class="inline-flex" [saTooltip]="row.chat ? 'Ver conversación' : 'Todavía no ha escrito por el chat'">
            <sa-button data-sk-dynamic data-sk-round variant="outlined" rounded="full" size="small" saTooltip="" icon="MessagesSquare" iconSize="16" [ariaLabel]="'Ver conversación de ' + (row.name || row.email)" [disabled]="!row.chat" (onClick)="chat(row)" />
          </span>
          <span class="inline-flex" [saTooltip]="row.mail ? 'Ver correo' : 'Todavía no hay correos'">
            <sa-button data-sk-dynamic data-sk-round variant="outlined" rounded="full" size="small" saTooltip="" icon="Mail" iconSize="16" [ariaLabel]="'Ver correo de ' + (row.name || row.email)" [disabled]="!row.mail" (onClick)="mail(row)" />
          </span>
        </div>
      </ng-template>

      <ng-template #subscriberCell let-row><span class="wrap-break-word" data-sk-dynamic>{{ row.email }}</span></ng-template>
      <ng-template #atCell let-row><span data-sk-dynamic>{{ row.at | date: 'd/M/y, h:mm a' }}</span></ng-template>
      <ng-template #welcomeCell let-row><span data-sk-dynamic>{{ row.welcomed ? 'Enviada' : '—' }}</span></ng-template>
      <ng-template #accountCell let-row><span data-sk-dynamic>{{ row.account ? 'Sí' : 'Todavía no' }}</span></ng-template>

      @if (view() === 'newsletter') {
        <sa-table
          [value]="subscriberRows()"
          [columns]="subscriberColumns"
          dataKey="email"
          itemLabel="correos"
          [cellTemplates]="{ email: subscriberCell, at: atCell, welcomed: welcomeCell, account: accountCell }"
          [loading]="!subscribers() && !subscribersError()"
          [skeletonPendingRows]="pendingSubscribers()"
          [pageReset]="pageReset()"
          [rows]="subscriberSize()"
          [lazy]="true"
          [lazyTotalRecords]="subscribers()?.total ?? 0"
          (pageChange)="page($event.page, $event.perPage)"
          tableMinWidth="40rem"
          [emptyMessage]="empty('subscribers', !subscribers() && !subscribersError(), subscribersError(), search.value ? 'Ningún correo coincide con la búsqueda.' : 'Todavía nadie se ha suscrito.')"
        />
      } @else {
      <sa-table
        [value]="rows()"
        [columns]="columns"
        dataKey="id"
        [cellTemplates]="{ name: customerCell, email: emailCell, phone: phoneCell, city: cityCell, orders: ordersCell, spent: spentCell, since: sinceCell, actions: actionsCell }"
        [loading]="(!data() || stale()) && !error()"
        [skeletonPendingRows]="pendingRows()"
        [pageReset]="pageReset()"
        [rows]="size()"
        [lazy]="true"
        [lazyTotalRecords]="data()?.total ?? 0"
        (pageChange)="page($event.page, $event.perPage)"
        tableMinWidth="86rem"
        [emptyMessage]="empty('rows', (!data() || stale()) && !error(), error(), search.value ? 'Ningún cliente coincide con la búsqueda.' : 'Todavía no se ha registrado ningún cliente.')"
      />
      }
    </section>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Customers {
  private readonly api = inject(CustomersService);
  private readonly skeleton = inject(SkeletonRowsService);
  private readonly session = inject(SessionService);
  private readonly router = inject(Router);
  /** Las filas por página elegidas en cada pestaña. */
  protected readonly size = signal(10);
  protected readonly subscriberSize = signal(10);
  protected readonly initials = initials;
  protected readonly color = avatarColor;
  protected readonly price = formatPrice;
  protected readonly dialed = dialedPhone;
  protected readonly search = new FormControl('');
  protected readonly data = signal<CustomerPage | null>(null);
  protected readonly error = signal('');
  protected readonly pageReset = signal(0);
  private index = 0;
  private latest = 0;
  private latestSubscribers = 0;
  /** Las cuentas en pantalla son de antes de cambiar de pestaña. */
  protected readonly stale = signal(false);
  protected readonly subscribersError = signal('');
  /** El fallo de la pestaña que se ve. */
  protected readonly problem = computed(() => (this.view() === 'newsletter' ? this.subscribersError() : this.error()));

  /** Las acciones llevan al chat o al correo: solo para quien ve el buzón. */
  protected readonly columns: SaTableColumn[] = [
    { field: 'name', header: 'Cliente', width: '17rem' },
    { field: 'email', header: 'Correo', width: '20rem' },
    { field: 'phone', header: 'Teléfono', width: '10rem' },
    { field: 'city', header: 'Ciudad', width: '9rem' },
    { field: 'orders', header: 'Pedidos', width: '7rem' },
    { field: 'spent', header: 'Comprado', width: '8rem' },
    { field: 'since', header: 'Registrado', width: '8rem' },
    ...(this.session.hasPermission('messages.read') ? [{ field: 'actions', header: 'Acciones', width: '7rem' }] : []),
  ];
  protected readonly rows = computed(() => (this.stale() ? [] : [...(this.data()?.items ?? [])]));
  protected readonly tabs: readonly SaTab[] = [
    { id: 'accounts', label: 'Cuentas' },
    { id: 'newsletter', label: 'Boletín' },
  ];
  protected readonly view = signal('accounts');
  protected readonly subscribers = signal<SubscriberPage | null>(null);
  protected readonly subscriberColumns: SaTableColumn[] = [
    { field: 'email', header: 'Correo', width: '20rem' },
    { field: 'at', header: 'Suscrito', width: '12rem' },
    { field: 'welcomed', header: 'Bienvenida', width: '8rem' },
    { field: 'account', header: 'Con cuenta', width: '8rem' },
  ];
  protected readonly subscriberRows = computed(() => [...(this.subscribers()?.items ?? [])]);
  protected readonly pendingSubscribers = computed<Subscriber[]>(() =>
    this.skeleton.pending('customers', 'subscribers', { email: 'correo@ejemplo.com', at: SAMPLE_DATE, welcomed: true, account: true }, 0).map((row) => ({ ...row, at: new Date(row.at).toISOString() })),
  );
  /** Solo las filas que anunció el API. */
  protected readonly pendingRows = computed<Customer[]>(() =>
    this.skeleton
      .pending('customers', 'rows', { name: 'Nombre y apellido', email: 'correo@ejemplo.com', phone: SAMPLE_PHONE, phoneText: ' ', city: 'Ciudad, Región', orders: 0, spent: 0, since: SAMPLE_DATE }, 0)
      // El API solo dice si hay teléfono; el que ya se cargó se dibuja tal cual. La ciudad ya viene entera, con su región.
      .map((row) => ({ ...row, phone: isFiller(row.phone) ? SAMPLE_PHONE : row.phone, phoneText: row.phoneText.trim() || isFiller(row.phoneText) ? row.phoneText : '', address: '', region: '', photo: null, since: new Date(row.since).toISOString() })),
  );
  protected readonly kpis = computed<readonly SaKpi[]>(() => {
    const summary = this.data()?.summary ?? (this.error() ? null : this.skeleton.figures('customers', { total: 0, recent: 0, buyers: 0 }));
    return [
      { label: 'Registrados', value: summary?.total ?? '—', meta: 'Cuentas de la tienda', icon: 'Users' },
      { label: 'Nuevos', value: summary?.recent ?? '—', meta: 'Últimos 30 días', icon: 'UserPlus' },
      { label: 'Con pedidos', value: summary?.buyers ?? '—', meta: 'Han comprado o pedido', icon: 'ShoppingBag' },
    ];
  });

  constructor() {
    this.search.valueChanges.pipe(debounceTime(300), takeUntilDestroyed()).subscribe(() => {
      this.index = 0;
      this.pageReset.update((value) => value + 1);
      this.reload();
    });
    void this.load();
  }

  protected show(view: string): void {
    if (view === this.view()) return;
    this.view.set(view);
    this.index = 0;
    this.pageReset.update((value) => value + 1);
    // Lo leído antes era de otra búsqueda u otra página: no se enseña mientras llega lo de ahora.
    if (view === 'newsletter') this.subscribers.set(null);
    else this.stale.set(true);
    this.reload();
  }

  /** Lo que se está viendo, con la búsqueda y la página de ahora. */
  protected reload(): void {
    void (this.view() === 'newsletter' ? this.loadSubscribers() : this.load());
  }

  private async loadSubscribers(): Promise<void> {
    const request = ++this.latestSubscribers;
    this.subscribersError.set('');
    try {
      const search = (this.search.value ?? '').trim().slice(0, 80);
      const result = await this.api.subscribers(search, this.index, this.subscriberSize());
      if (request !== this.latestSubscribers) return;
      this.subscribers.set(result);
      if (!search && !this.index) this.skeleton.learn('customers', { subscribers: result.items.map((row) => ({ email: row.email, at: Date.parse(row.at) || 0, welcomed: row.welcomed, account: row.account })) });
    } catch (failure) {
      if (request === this.latestSubscribers) this.subscribersError.set(failure instanceof Error ? failure.message : 'No se pudo cargar el boletín.');
    }
  }

  /** Lo que se dice sin filas. Cargando, «no hay» solo si el API ya anunció cero. */
  protected empty(list: 'rows' | 'subscribers', loading: boolean, failure: string, none: string): string {
    // Si no se pudo leer, no se sabe si hay alguien.
    if (failure) return 'La lista no se pudo cargar.';
    if (!loading || this.skeleton.count('customers', list) === 0) return none;
    return list === 'rows' ? 'Cargando clientes…' : 'Cargando correos…';
  }

  /** La ciudad con su departamento; vacío si no la ha dicho. */
  protected place(customer: Pick<Customer, 'city' | 'region'>): string {
    return [customer.city, customer.region].filter(Boolean).join(', ');
  }

  protected chat(customer: Customer): void {
    if (customer.chat) void this.router.navigate(['/conversations'], { queryParams: { chat: customer.chat } });
  }

  protected mail(customer: Customer): void {
    void this.router.navigate(['/mail'], { queryParams: { thread: customer.email } });
  }

  protected page(page: number, size: number): void {
    (this.view() === 'newsletter' ? this.subscriberSize : this.size).set(size);
    this.index = page - 1;
    this.reload();
  }

  protected async load(): Promise<void> {
    const request = ++this.latest;
    this.error.set('');
    try {
      const search = (this.search.value ?? '').trim().slice(0, 80);
      const result = await this.api.list(search, this.index, this.size());
      // Una respuesta de una búsqueda anterior no pisa a la nueva.
      if (request !== this.latest) return;
      this.data.set(result);
      this.stale.set(false);
      if (!search && !this.index) {
        const seen = result.items.map((row) => ({ name: row.name || row.email, email: row.email, phone: row.phone, phoneText: row.phone ? this.dialed(row.phone).text : '', city: this.place(row), orders: row.orders, spent: row.spent, since: Date.parse(row.since) || 0 }));
        this.skeleton.learn('customers', { rows: seen, summary: [result.summary] });
      }
    } catch (failure) {
      if (request === this.latest) this.error.set(failure instanceof Error ? failure.message : 'No se pudieron cargar los clientes.');
    }
  }
}
