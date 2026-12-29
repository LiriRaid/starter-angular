import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, computed, inject, input, signal } from '@angular/core';
import { RouterLink } from '@angular/router';

import { ORDER_STATUS, type OrderStatus } from '@shared/orders/orders.service';
import { formatPrice } from '@shared/utils/format-price';
import { CardDragReorder } from '@shared/utils/card-drag-reorder';
import { avatarColor, initials } from '@shared/utils/contact-face';
import { elapsedLabel, timeAgo } from '@shared/utils/conversation-time';
import { dialedPhone } from '@shared/utils/format-phone-number';
import { SaAvatar } from '@shared/components/sa-avatar/sa-avatar';
import { SaIcon } from '@shared/components/sa-icon/sa-icon';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

export interface ContactOrder {
  readonly id: string;
  readonly number: number;
  readonly status: OrderStatus;
  readonly total: number;
  readonly createdAt?: string;
}

export type ContactStatus = 'open' | 'pending' | 'resolved';

const STATUS_LABELS: Readonly<Record<ContactStatus, string>> = { open: 'Abierto', pending: 'En espera', resolved: 'Resuelto' };

/** De qué lado está la espera y desde cuándo. */
export interface ContactWaiting {
  readonly kind: 'agent' | 'customer' | 'pending' | 'resolved';
  readonly since: string;
}

export interface ContactDetails {
  readonly phone?: string | null;
  readonly address?: string | null;
  readonly city?: string | null;
  /** Provincia, estado o departamento. */
  readonly region?: string | null;
}

const WAITING: Readonly<Record<ContactWaiting['kind'], { readonly title: string; readonly caption: string }>> = {
  agent: { title: 'Esperando tu respuesta', caption: 'desde el último mensaje del cliente' },
  customer: { title: 'Esperando al cliente', caption: 'desde el último mensaje tuyo' },
  pending: { title: 'En espera', caption: 'desde el último mensaje' },
  resolved: { title: 'Conversación resuelta', caption: 'desde que se resolvió' },
};

const CARDS = ['conversation', 'contact', 'orders'] as const;

/**
 * Lo necesario para atender a quien escribe: cuánto lleva esperando, quién es, cómo va la conversación, cómo contactarlo
 * y qué ha pedido. Las tarjetas de abajo se reordenan arrastrando su asa (o con las flechas).
 */
@Component({
  selector: 'sa-contact-panel',
  imports: [SaNativeButton, DatePipe, RouterLink, SaAvatar, SaIcon, SaSkeletonRegion, SaTooltip],
  templateUrl: './sa-contact-panel.html',
  styleUrl: './sa-contact-panel.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaContactPanel {
  readonly name = input.required<string>();
  readonly email = input.required<string>();
  readonly photo = input<string | null | undefined>(null);
  readonly channel = input<'chat' | 'mail'>('chat');
  readonly loading = input(false);
  readonly verified = input<boolean | null>(null);
  readonly waiting = input<ContactWaiting | null>(null);
  readonly status = input<ContactStatus | ''>('');
  readonly code = input('');
  readonly since = input<string | null>(null);
  readonly firstReply = input<string | null>(null);
  /** Con un remitente automático no hay respuesta que esperar. */
  readonly answerable = input(true);
  readonly messages = input<number | null>(null);
  readonly details = input<ContactDetails | null>(null);
  readonly customerSince = input<string | null>(null);
  readonly orders = input<readonly ContactOrder[]>([]);
  /** Cuántos pedidos se dibujan mientras llegan; con 0, que todavía no ha pedido. */
  readonly pendingOrders = input(1);

  protected readonly pendingRows = computed(() => Array.from({ length: this.pendingOrders() }, (_, index) => index));
  protected readonly drag = new CardDragReorder(CARDS);
  protected readonly initials = initials;
  protected readonly color = avatarColor;
  protected readonly price = formatPrice;
  protected readonly statusNames = ORDER_STATUS;
  protected readonly statusLabels = STATUS_LABELS;
  protected readonly ago = timeAgo;
  protected readonly dialed = computed(() => (this.details()?.phone ? dialedPhone(this.details()!.phone!) : null));
  protected readonly channelLabel = computed(() => (this.channel() === 'mail' ? 'Correo' : 'Chat web'));
  protected readonly spent = computed(() => this.orders().filter((order) => order.status === 'approved').reduce((sum, order) => sum + order.total, 0));
  private readonly now = signal(Date.now());
  protected readonly banner = computed(() => {
    const waiting = this.waiting();
    return waiting ? { ...WAITING[waiting.kind], kind: waiting.kind, elapsed: elapsedLabel(waiting.since, this.now()) } : null;
  });

  constructor() {
    // El contador corre cada segundo.
    const tick = setInterval(() => this.now.set(Date.now()), 1000);
    inject(DestroyRef).onDestroy(() => clearInterval(tick));
  }

  protected onGripKey(card: string, event: KeyboardEvent): void {
    const delta = event.key === 'ArrowUp' ? -1 : event.key === 'ArrowDown' ? 1 : 0;
    if (!delta) return;
    event.preventDefault();
    const grip = event.currentTarget as HTMLElement;
    if (this.drag.move(card, delta)) setTimeout(() => grip.focus());
  }
}
