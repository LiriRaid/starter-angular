import { TestBed } from '@angular/core/testing';
import { signal } from '@angular/core';
import { provideRouter } from '@angular/router';

import { PendingService, type PendingItem } from '@shared/inbox/pending.service';
import { HeaderNotifications } from './header-notifications';

describe('HeaderNotifications', () => {
  const history = signal<readonly PendingItem[]>([]);
  const total = signal(0);
  const orders = signal(0);
  const messages = signal(0);
  const chats = signal(0);
  const open = vi.fn();

  // jsdom no tiene la API de popover.
  beforeAll(() => (HTMLElement.prototype.hidePopover ??= () => undefined));

  const create = async () => {
    TestBed.configureTestingModule({ imports: [HeaderNotifications], providers: [provideRouter([]), { provide: PendingService, useValue: { history, total, orders, messages, chats, open } }] });
    const fixture = TestBed.createComponent(HeaderNotifications);
    await fixture.whenStable();
    return { fixture, element: fixture.nativeElement as HTMLElement };
  };

  it('no muestra nada que contar y lo dice', async () => {
    history.set([]);
    total.set(0);
    const { element } = await create();
    expect(element.querySelector('.bell-count')).toBeNull();
    expect(element.textContent).toContain('Sin avisos esta semana');
  });

  it('cuenta lo que está esperando y lleva a cada cosa', async () => {
    const item: PendingItem = { kind: 'order', key: 'o1', title: 'Comprobante del pedido #1001', detail: 'Carla · L 500', at: new Date().toISOString() };
    history.set([item, { kind: 'like', key: 'p1:2026-12-24', title: 'Blusa', detail: 'Me gusta de hoy', likes: 3, image: 'https://x.test/b.webp', at: new Date().toISOString() }]);
    total.set(120);
    orders.set(30);
    messages.set(2);
    chats.set(1);
    const { element } = await create();
    // Lo que falta por atender, aunque la lista solo traiga los primeros.
    expect(element.textContent).toContain('33 pendientes');
    expect(element.querySelector('.bell-count')?.textContent?.trim()).toBe('99+');
    element.querySelector<HTMLButtonElement>('.bell-item')!.click();
    expect(open).toHaveBeenCalledWith(item);
    expect(element.querySelector('a[href="/notifications"]')).not.toBeNull();
    const like = element.querySelectorAll('.bell-item')[1]!;
    expect(like.querySelector('img')?.getAttribute('src')).toBe('https://x.test/b.webp');
    expect(like.querySelector('[data-likes]')?.textContent?.trim()).toBe('3');
  });
});
