import { PROSE_WEIGHT, fillerShape, fillerText, shapeOf } from '@shared/utils/skeleton-rows';
import type { ChatMessage, MessageShape } from './chats.service';

/**
 * La forma de un hilo: cuánto mide cada mensaje, sin lo que dice. Tu API la manda con cada fila de la lista (`shape`) y el
 * skeleton dibuja las mismas burbujas que van a llegar. Estas funciones la calculan de los datos de ejemplo y de cada hilo
 * que se abre.
 */

/** De cuántos mensajes se dibuja la forma: los últimos, que son los que se ven al abrir. */
export const SHAPED_MESSAGES = 20;
/** Un renglón parejo, y el último, más corto, cuando solo se sabe cuántos son; en centésimas de em. */
const EVEN_LINE = 2500;
const LAST_LINE = 950;

/** Los párrafos de un cuerpo con formato; el de texto simple se parte por sus saltos (`<` y `>` son letras suyas). */
export const paragraphsOf = (body: string): string[] =>
  body
    .replace(/<br\s*\/?>|<\/(p|li|div|blockquote)>/g, '\n')
    .replace(/<[^>]+>/g, '')
    .replace(/\n$/, '')
    .split('\n');

/** La forma de cada párrafo de un cuerpo, con formato (`html`) o de texto simple. */
export const proseShapes = (body: string, html: boolean): string[] => (html ? paragraphsOf(body) : body.split('\n')).map((paragraph) => shapeOf(paragraph, PROSE_WEIGHT));

/** El relleno de cada párrafo de una forma; `''` es un renglón en blanco. */
export const paragraphFillers = (shape: { readonly text?: readonly string[]; readonly lines: number }): readonly string[] =>
  shape.text?.map((paragraph) => paragraph && fillerShape(paragraph)) ?? Array.from({ length: shape.lines }, (_, line) => fillerText(line === shape.lines - 1 ? LAST_LINE : EVEN_LINE));

/** Las formas de los últimos mensajes de un chat; de los sucesos, solo los que se anotan en el hilo. */
export function chatShapes(messages: readonly ChatMessage[]): MessageShape[] {
  return messages
    .filter((message) => message.from !== 'event' || message.body === 'resolved' || message.body === 'reopened')
    .slice(-SHAPED_MESSAGES)
    .map((message) => {
      const file = message.files?.[0];
      const text = message.from === 'event' || !message.body ? [] : proseShapes(message.body, message.from !== 'visitor');
      return {
        from: message.from,
        kind: message.from === 'event' ? 'event' : !file ? 'text' : file.type.startsWith('image/') ? 'image' : 'file',
        lines: text.length,
        text,
        ...(message.from === 'note' && message.author && { author: shapeOf(message.author) }),
        quote: !!message.replyTo,
        at: message.at,
      };
    });
}
