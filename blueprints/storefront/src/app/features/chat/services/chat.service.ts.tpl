import type { ChatHistory, ChatSession } from '@shared/store-sections/chat/chat-port';

export type { ChatHistory, ChatSession } from '@shared/store-sections/chat/chat-port';

/**
 * El chat con la tienda. Mientras no conectas tu API, el de ejemplo (`InMemoryChatService`), que contesta solo; con ella,
 * `HttpChatService`, y los mensajes llegan a Conversaciones del backoffice. Se elige en `data.providers.ts`. Con cuenta,
 * tu backend toma su correo; sin ella, abre la conversación con el nombre y el correo que escriba.
 */
export abstract class ChatService {
  /** La conversación de la cuenta que entró, para seguirla desde cualquier dispositivo. */
  abstract mine(): Promise<{ readonly id: string } | null>;
  /** `captcha` es la prueba de persona: la pide tu backend a quien escribe sin cuenta. */
  abstract start(name: string, email: string, message: string, captcha?: string): Promise<ChatHistory & { readonly token: string }>;
  abstract send(session: ChatSession, message: string, files?: readonly string[]): Promise<ChatHistory>;
  /** Ya se vio lo que escribió la tienda: el equipo lo ve como leído. */
  abstract seen(session: ChatSession): Promise<void>;
  abstract history(session: ChatSession): Promise<ChatHistory>;
  /** Sube un archivo a la conversación; devuelve su ruta para mandarla en el mensaje. */
  abstract upload(session: ChatSession, file: File): Promise<string>;
  /** El enlace a un archivo de esta conversación, o `null`. */
  abstract fileUrl(session: ChatSession, path: string): Promise<string | null>;
  /** Avisa cuando cambia la conversación; el aviso no trae datos. Devuelve cómo dejar de escuchar. */
  abstract watch(id: string, listener: () => void): Promise<() => void>;
}
