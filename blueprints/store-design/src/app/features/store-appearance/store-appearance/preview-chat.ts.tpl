import { signal, type Provider } from '@angular/core';

import { STORE_CHAT, type ChatHistory, type StoreChatPort } from '@shared/store-sections/chat/chat-port';

const SAMPLE: ChatHistory = {
  id: 'muestra',
  name: 'Clienta de ejemplo',
  status: 'open',
  messages: [
    { id: 1, from: 'visitor', body: '¿Tienen la blusa en variante M?', at: '2026-12-24T16:00:00Z' },
    { id: 2, from: 'support', body: '<p>Sí, nos queda en variante <strong>M</strong>.</p>', at: '2026-12-24T16:02:00Z' },
  ],
};

/** El chat de la tienda en la vista previa: una conversación de muestra; nada se envía ni se guarda. */
export function providePreviewChat(colors: () => StoreChatPort['colors']): Provider {
  return {
    provide: STORE_CHAT,
    useFactory: (): StoreChatPort => {
      return {
        customer: signal(null),
        colors: colors(),
        start: async () => undefined,
        savedName: async () => '',
        mine: async () => null,
        begin: async () => ({ ...SAMPLE, token: '' }),
        send: async () => SAMPLE,
        history: async () => SAMPLE,
        upload: async () => '',
        fileUrl: async () => null,
        watch: async () => () => undefined,
        seen: async () => undefined,
        stored: () => ({ id: SAMPLE.id, token: '' }),
        keep: () => undefined,
      };
    },
  };
}
