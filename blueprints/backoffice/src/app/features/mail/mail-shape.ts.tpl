import { SHAPED_MESSAGES, proseShapes } from '@shared/inbox/thread-shape';
import { shapeOf } from '@shared/utils/skeleton-rows';
import type { MailMessage, MailShape } from './services/inbox.service';

/** Las formas de los últimos correos de un hilo, sin su texto: lo que tu API manda en `shape` con cada fila del buzón. */
export function mailShapes(messages: readonly MailMessage[]): MailShape[] {
  return messages.slice(-SHAPED_MESSAGES).map((message) => {
    const note = message.direction === 'note';
    const text = note && message.html ? proseShapes(message.html, true) : proseShapes(message.body, false);
    return {
      from: message.direction,
      kind: !note && message.html ? 'design' : 'text',
      lines: text.length,
      text,
      ...(!note && { subject: shapeOf(message.subject || '(sin asunto)') }),
      ...(message.author && { author: shapeOf(message.author) }),
      automatic: message.automatic,
      files: message.files?.length ?? 0,
      at: message.at,
    };
  });
}
