import { ChangeDetectionStrategy, Component, DOCUMENT, computed, inject, input, type Provider } from '@angular/core';

import { AccountService } from '@shared/account/account.service';
import { CaptchaService } from '@shared/account/captcha.service';
import { CHAT_KEY } from '@shared/chat/chat-key';
import { ChatService } from '@features/chat/services/chat.service';
import { OrdersService } from '@shared/orders/orders.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { storeChat } from '@shared/store-design/store-design';
import { storeVariables } from '@shared/store-design/store-theme';
import { STORE_CHAT, type ChatSession, type StoreChatPort } from '@shared/store-sections/chat/chat-port';
import { StoreChat } from '@shared/store-sections/chat/store-chat';

/** El chat con los datos de verdad. */
function provideStoreChat(): Provider {
  return {
    provide: STORE_CHAT,
    useFactory: (): StoreChatPort => {
      const chat = inject(ChatService);
      const account = inject(AccountService);
      const captcha = inject(CaptchaService);
      const orders = inject(OrdersService);
      const store = inject(StorefrontService);
      const storage = inject(DOCUMENT).defaultView?.localStorage;
      const customer = computed(() => account.customer());
      return {
        customer,
        colors: computed(() => storeVariables(store.look())),
        start: () => account.start(),
        savedName: async () => (await orders.profile())?.name ?? '',
        mine: () => chat.mine(),
        // Con cuenta no se pide la prueba de persona.
        begin: async (name, email, message) => chat.start(name, email, message, customer() ? undefined : await captcha.token()),
        send: (session, message, files) => chat.send(session, message, files),
        history: (session) => chat.history(session),
        upload: (session, file) => chat.upload(session, file),
        fileUrl: (session, path) => chat.fileUrl(session, path),
        watch: (id, listener) => chat.watch(id, listener),
        seen: (session) => chat.seen(session),
        stored: () => {
          try {
            const saved = JSON.parse(storage?.getItem(CHAT_KEY) ?? 'null') as ChatSession | null;
            // Sin llave es la conversación de la cuenta: la abre la sesión.
            return saved?.id && typeof saved.token === 'string' ? { id: saved.id, token: saved.token } : null;
          } catch {
            return null;
          }
        },
        keep: (session) => {
          try {
            if (session) storage?.setItem(CHAT_KEY, JSON.stringify(session));
            else storage?.removeItem(CHAT_KEY);
          } catch {
            // Sin almacenamiento la conversación dura lo que dure la pestaña.
          }
        },
      };
    },
  };
}

/** El botón flotante del chat de la tienda. */
@Component({
  selector: '__PREFIX__-chat-widget',
  imports: [StoreChat],
  providers: [provideStoreChat()],
  template: '@if (look(); as chat) {<__PREFIX__-store-chat [heading]="chat.title" [subheading]="chat.subtitle" [logo]="chat.logo" [startOpen]="startOpen()" />}',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ChatWidget {
  private readonly store = inject(StorefrontService);
  readonly startOpen = input(false);
  /** La sección «Chat» del diseño publicado; apagada, no hay botón. */
  protected readonly look = computed(() => storeChat(this.store.design().sections));
}
