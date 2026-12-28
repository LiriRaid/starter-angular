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

describe('StoreChat inside a preview frame', () => {
  it('spans the height of the frame, so the panel is measured against it and not against its own messages', async () => {
    TestBed.configureTestingModule({ imports: [StoreChat], providers: [{ provide: STORE_CHAT, useValue: port }] });
    const fixture = TestBed.createComponent(StoreChat);
    fixture.componentRef.setInput('contained', true);
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent).join('');
    expect(styles).toMatch(/\.is-contained[^{}]*\.chat\[[^\]]*\]\s*\{[^}]*top: 1rem/);
  });
});
