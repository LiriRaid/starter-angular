import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { STORE_CHAT, type StoreChatPort } from './chat-port';
import { StoreChat } from './store-chat';

const port = {
  customer: signal(null),
  colors: signal({}),
  start: async () => undefined,
  savedName: async () => '',
  mine: async () => null,
  stored: () => null,
  keep: () => undefined,
} as unknown as StoreChatPort;

describe('StoreChat dentro del marco de una vista previa', () => {
  it('ocupa el alto del marco, así el panel se mide contra él y no contra sus propios mensajes', async () => {
    TestBed.configureTestingModule({ imports: [StoreChat], providers: [{ provide: STORE_CHAT, useValue: port }] });
    const fixture = TestBed.createComponent(StoreChat);
    fixture.componentRef.setInput('contained', true);
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent).join('');
    expect(styles).toMatch(/\.is-contained[^{}]*\.chat\[[^\]]*\]\s*\{[^}]*top: 1rem/);
  });
});
