import { DOCUMENT, Injectable, inject, signal } from '@angular/core';
import { Router } from '@angular/router';

import { AlertService } from '@shared/services';
import { askToNotify, away, notifyAway } from '@shared/utils/attention';
import { SessionsDialogService } from '@shared/sessions/sessions-dialog.service';
import { NotificationSound } from './notification-sound';
import { PendingSource, type Pending, type PendingItem } from './pending.source';

export type { Pending, PendingItem } from './pending.source';

const ICONS: Record<PendingItem['kind'], string> = { order: 'Receipt', message: 'Mail', chat: 'MessagesSquare', mention: 'AtSign', 'mail-mention': 'AtSign', like: 'Heart', session: 'Smartphone' };
/** El icono de cada clase de aviso, el mismo en la campana y en «Notificaciones». */
export const noticeIcon = (kind: PendingItem['kind']): string => ICONS[kind];

const TOAST_MS = 8000;

/** La semana de avisos más lo que sigue pendiente aunque sea más viejo o ya no quepa en ella. */
function bellList(week: readonly PendingItem[], waiting: readonly PendingItem[]): readonly PendingItem[] {
  const keyOf = (item: PendingItem) => `${item.kind}|${item.key}|${item.title}`;
  const listed = new Set(week.map(keyOf));
  return [...week, ...waiting.filter((item) => !listed.has(keyOf(item)))].sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
}

/** Lo que espera al administrador en cualquier pantalla: pedidos nuevos, comprobantes por revisar y correos sin leer. */
@Injectable({ providedIn: 'root' })
export class PendingService {
  private readonly source = inject(PendingSource);
  private readonly alerts = inject(AlertService);
  private readonly router = inject(Router);
  private readonly sound = inject(NotificationSound);
  private readonly sessions = inject(SessionsDialogService);
  private readonly document = inject(DOCUMENT);

  private readonly pendingOrders = signal(0);
  private readonly pendingMessages = signal(0);
  private readonly list = signal<readonly PendingItem[]>([]);
  private readonly unseen = signal(0);
  private readonly pendingChats = signal(0);
  readonly chats = this.pendingChats.asReadonly();
  readonly orders = this.pendingOrders.asReadonly();
  readonly messages = this.pendingMessages.asReadonly();
  readonly items = this.list.asReadonly();
  private readonly week = signal<readonly PendingItem[]>([]);
  readonly history = this.week.asReadonly();
  private readonly answer = signal<'loading' | 'ready' | 'failed'>('loading');
  /** Si la semana de avisos ya llegó; `failed`, solo cuando nunca llegó. */
  readonly historyState = this.answer.asReadonly();
  /** Lo que marcan la campana y «Notificaciones»: mirarlo lo deja en cero; «Órdenes» y «Buzón» siguen con lo que falta. */
  readonly total = this.unseen.asReadonly();

  /** La conversación abierta en el Buzón (su correo) o en Conversaciones (su id): lo que llegue a ella ya se está viendo. */
  readonly reading = signal<string | null>(null);

  /** La hora de lo más nuevo que ya se conocía: solo suena lo posterior, no lo viejo que asoma al resolver otra cosa. */
  private newest: number | null = null;
  /** Cuántos «me gusta» llevaba cada aviso ya oído: quitar y poner el corazón no vuelve a sonar. */
  private readonly heardLikes = new Map<string, number>();
  private latest = 0;

  /** Empieza a contar y a escuchar; devuelve cómo dejar de hacerlo. */
  start(): () => void {
    void this.refresh();
    // El permiso de avisos del sistema solo se puede pedir con un gesto que el navegador dé por bueno: en una pantalla
    // táctil, poner el dedo (o la tecla Escape) no cuenta, así que se espera al que sí.
    const asked = new AbortController();
    const ask = () => {
      if (this.document.defaultView?.navigator.userActivation?.isActive === false) return;
      asked.abort();
      askToNotify();
    };
    for (const gesture of ['pointerup', 'click', 'keydown']) this.document.addEventListener(gesture, ask, { signal: asked.signal });
    const leave = this.source.watch(() => void this.refresh());
    return () => {
      asked.abort();
      leave();
      this.latest++;
      this.newest = null;
      this.heardLikes.clear();
      this.pendingOrders.set(0);
      this.pendingMessages.set(0);
      this.list.set([]);
      this.week.set([]);
      this.answer.set('loading');
      this.unseen.set(0);
      this.pendingChats.set(0);
    };
  }

  async refresh(): Promise<void> {
    const request = ++this.latest;
    // Al reintentar tras un fallo se ve que está cargando.
    if (this.answer() === 'failed') this.answer.set('loading');
    let pending: Pending;
    try {
      pending = await this.source.fetch();
    } catch {
      if (request === this.latest && this.answer() === 'loading') this.answer.set('failed');
      return;
    }
    if (request !== this.latest) return;
    this.answer.set('ready');
    this.pendingOrders.set(pending.orders ?? 0);
    this.pendingMessages.set(pending.messages ?? 0);
    this.pendingChats.set(pending.chats ?? 0);
    this.list.set(pending.items ?? []);
    this.unseen.set(pending.unseen ?? (pending.orders ?? 0) + (pending.messages ?? 0));
    this.week.set(bellList(pending.history ?? [], this.list()));
    // Suena lo pendiente nuevo y cada producto que recibe otro «me gusta».
    const heard = [...this.list(), ...this.week().filter((item) => item.kind === 'like')];
    const known = this.newest;
    const grew = (item: PendingItem) => item.kind !== 'like' || (item.likes ?? 0) > (this.heardLikes.get(item.key) ?? 0);
    const fresh = known === null ? [] : heard.filter((item) => Date.parse(item.at) > known && grew(item) && !this.viewing(item));
    for (const item of heard) if (item.kind === 'like') this.heardLikes.set(item.key, Math.max(item.likes ?? 0, this.heardLikes.get(item.key) ?? 0));
    this.newest = Math.max(known ?? 0, ...heard.map((item) => Date.parse(item.at) || 0));
    if (fresh.length) this.announce(fresh);
  }

  /** Los avisos quedan vistos para esta persona; en sus otros equipos, desde la siguiente lectura. */
  async markSeen(): Promise<void> {
    if (!this.unseen()) return;
    this.unseen.set(0);
    await this.source.markSeen().catch(() => undefined);
  }

  /** La cifra del botón de un feature en el menú. */
  badge(id: string): number {
    return id === 'orders' ? this.orders() : id === 'mail' ? this.messages() : id === 'conversations' ? this.chats() : id === 'notifications' ? this.total() : 0;
  }

  open(item: PendingItem): void {
    if (item.kind === 'session') {
      this.sessions.open();
      return;
    }
    if (item.kind === 'like') {
      void this.router.navigate(['/notifications']);
      return;
    }
    if (item.kind === 'mail-mention') {
      void this.router.navigate(['/mail'], { queryParams: { thread: item.key } });
      return;
    }
    if (item.kind === 'chat' || item.kind === 'mention') {
      void this.router.navigate(['/conversations'], { queryParams: { chat: item.key } });
      return;
    }
    void this.router.navigate([item.kind === 'order' ? '/orders' : '/mail'], { queryParams: item.kind === 'order' ? { status: item.status ?? 'review', order: item.key } : { thread: item.key } });
  }

  private viewing(item: PendingItem): boolean {
    // En otra pestaña u otra ventana no se está viendo, aunque sea la conversación abierta.
    return (item.kind === 'message' || item.kind === 'chat') && this.reading() === item.key && !away(this.document);
  }

  private announce(fresh: readonly PendingItem[]): void {
    this.sound.play();
    const [first] = fresh;
    const many = fresh.length > 1;
    const title = many ? `${fresh.length} avisos nuevos` : first.title;
    const detail = many ? first.title : first.kind === 'like' ? `${first.likes} me gusta` : first.detail;
    this.alerts.showInfo(title, detail, { label: 'Ver', execute: () => this.open(first) }, TOAST_MS);
    if (away(this.document)) notifyAway(title, detail, `${first.kind}-${first.key}`, () => this.open(first));
  }
}
