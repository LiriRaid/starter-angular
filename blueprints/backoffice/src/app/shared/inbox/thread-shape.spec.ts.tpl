import { isFiller } from '@shared/utils/skeleton-rows';
import type { ChatMessage } from './chats.service';
import { SHAPED_MESSAGES, chatShapes, paragraphFillers, paragraphsOf } from './thread-shape';

const message = (extra: Partial<ChatMessage>): ChatMessage => ({ id: 1, from: 'visitor', body: 'Hola, ¿tienen envío?', at: '2026-12-24T10:00:00Z', ...extra });

describe('la forma de un hilo', () => {
  it('dice cuánto mide cada palabra de cada párrafo, nunca lo que dice', () => {
    const [shape] = chatShapes([message({ from: 'support', body: '<p>Hola, Ana.</p><p>Sí enviamos</p>' })]);
    expect(shape!.text).toHaveLength(2);
    expect(shape!.text!.map((paragraph) => paragraph.split(' ').length)).toEqual([2, 2]);
    expect(JSON.stringify(shape)).not.toMatch(/Ana|enviamos/);
  });

  it('separa los párrafos de un texto con formato y de uno simple', () => {
    expect(paragraphsOf('<p>Uno</p><ul><li>dos</li></ul>')).toEqual(['Uno', 'dos']);
    expect(paragraphsOf('Uno\n\ntres')).toEqual(['Uno', '', 'tres']);
    // Lo que escribe un visitante es texto: sus signos no son etiquetas.
    expect(chatShapes([message({ body: 'a < 40 y > 36' })])[0]!.text![0]!.split(' ')).toHaveLength(6);
  });

  it('distingue fotos, archivos y citas, y deja fuera los sucesos que el hilo no anota', () => {
    const file = (type: string) => [{ path: 'a', name: 'a', type, size: 1 }];
    const shapes = chatShapes([
      message({ body: '', files: file('image/webp') }),
      message({ body: '', files: file('application/pdf'), replyTo: { id: 1, from: 'visitor', preview: 'Hola' } }),
      message({ from: 'event', body: 'pending' }),
      message({ from: 'event', body: 'resolved' }),
      message({ from: 'note', author: 'Luz Equipo' }),
    ]);
    expect(shapes.map(({ kind, quote }) => [kind, quote])).toEqual([['image', false], ['file', true], ['event', false], ['text', false]]);
    expect(shapes.at(-1)!.author).toMatch(/^\d+ \d+$/);
  });

  it('solo describe los últimos mensajes', () => {
    expect(chatShapes(Array.from({ length: 50 }, (_, id) => message({ id })))).toHaveLength(SHAPED_MESSAGES);
  });

  it('rellena cada párrafo con su medida, y con renglones parejos si solo se sabe cuántos son', () => {
    expect(paragraphFillers({ lines: 2, text: ['310 420', ''] }).map((text) => text && isFiller(text))).toEqual([true, '']);
    const even = paragraphFillers({ lines: 3 });
    expect(even).toHaveLength(3);
    expect(even[2]!.length).toBeLessThan(even[0]!.length);
  });
});
