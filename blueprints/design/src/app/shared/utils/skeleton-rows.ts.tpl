/**
 * Las filas de una lista que carga, armadas con lo que el API dijo de ella: solo números, ni vistas ni datos. Cada texto es
 * un relleno invisible que mide lo mismo que el real, así la vista de siempre se acomoda sola (renglones, chips, columnas)
 * y las barras caen donde va a estar cada dato.
 */

/** Lee un número de la pista por su clave (`lista`, `lista:fila:campo`); `null` si el API no lo dijo. */
export type SkeletonHintReader = (key: string) => number | null;

/** Las filas que detalla el API (`MAX_DETAILED_ROWS` de `skeleton-hints.mjs`): de las demás solo se sabe que están. */
const DETAILED_ROWS = 30;
/** Espacios que miden lo mismo en cualquier letra: 1, ½ y ¼ de em. */
const EM_SPACE = '\u2003';
const HALF_SPACE = '\u2002';
const QUARTER_SPACE = '\u2005';
/** Une los espacios en una «palabra» que no se parte, y no deja que un `trim` la borre. */
const JOINER = '\u2060';
/** El relleno va en palabras separadas por un espacio normal, para que salte de renglón donde lo haría un texto. */
const WORD_EM = 2.75;
const GAP_EM = 0.28;

function fillerWord(em: number): string {
  const quarters = Math.max(1, Math.round(em * 4));
  const spaces = EM_SPACE.repeat(Math.floor(quarters / 4)) + HALF_SPACE.repeat(Math.floor((quarters % 4) / 2)) + QUARTER_SPACE.repeat(quarters % 2);
  return JOINER + [...spaces].join(JOINER) + JOINER;
}

/** Un texto que no se ve y mide `centiEm` centésimas de em. */
export function fillerText(centiEm: number): string {
  const words: string[] = [];
  for (let left = centiEm / 100; left > 0 || words.length === 0; left -= WORD_EM + GAP_EM) words.push(fillerWord(Math.min(WORD_EM, left)));
  return words.join(' ');
}

/** Si ese texto es relleno y no un dato. */
export const isFiller = (text: string): boolean => text.trimStart().startsWith(JOINER);

/**
 * Las filas de `list` mientras carga. `sample` es una fila de ejemplo: dice qué campos trae la pista (textos, números o sí
 * y no) y es lo que se dibuja si el API no dijo nada, con `fallback` filas. Un campo que el API no mandó queda vacío en esa
 * fila; uno `''` o `null` en el ejemplo se deja como está.
 */
export function pendingFrom<T extends object>(read: SkeletonHintReader, list: string, sample: T, fallback: number): (T & { readonly id: string })[] {
  const count = read(list);
  return Array.from({ length: count ?? fallback }, (_, position) => {
    const id = `pending-${list}-${position}`;
    if (count === null || position >= DETAILED_ROWS) return { ...sample, id };
    const fields = Object.entries(sample).map(([field, value]: [string, unknown]) => {
      const hint = read(`${list}:${position}:${field}`);
      if (typeof value === 'string') return [field, value && (hint === null ? '' : fillerText(hint))];
      if (typeof value === 'number') return [field, hint ?? 0];
      if (typeof value === 'boolean') return [field, hint === 1];
      return [field, value];
    });
    return { ...(Object.fromEntries(fields) as T), id };
  });
}

let ruler: CanvasRenderingContext2D | null | undefined;

/** Cuánto mide un texto en centésimas de em, con la letra de la app. */
function textWidth(text: string): number {
  if (ruler === undefined) {
    ruler = typeof CanvasRenderingContext2D === 'undefined' ? null : (document.createElement('canvas').getContext?.('2d') ?? null);
    if (ruler) ruler.font = `500 100px ${getComputedStyle(document.body).fontFamily}`;
  }
  return Math.round(ruler ? ruler.measureText(text).width : text.length * 55);
}

/** Lo mismo que dice el API, medido de lo que la pantalla acaba de cargar: la próxima carga ya lo sabe. Vive en memoria. */
export function hintsOf(list: string, rows: readonly object[]): Record<string, number> {
  const hints: Record<string, number> = { [list]: rows.length };
  rows.slice(0, DETAILED_ROWS).forEach((row, position) => {
    for (const [field, value] of Object.entries(row) as [string, unknown][]) {
      const key = `${list}:${position}:${field}`;
      if (typeof value === 'string') {
        if (value) hints[key] = textWidth(value);
      } else if (typeof value === 'number') hints[key] = value;
      else if (typeof value === 'boolean') hints[key] = Number(value);
    }
  });
  return hints;
}
