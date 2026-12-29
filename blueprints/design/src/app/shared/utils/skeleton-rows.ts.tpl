/**
 * Las filas de una lista que carga, sin vistas ni datos: cada texto es un relleno invisible que mide lo que mide el real,
 * así la vista de siempre se acomoda sola (renglones, chips, columnas) y las barras caen donde va a estar cada dato. De un
 * texto la pista dice el largo de cada palabra o, si solo se sabe eso, el total.
 */

/** Lee la pista por su clave (`lista`, `lista:fila:campo`); `null` si no se sabe. Una cadena es una forma (`SKELETON_SHAPE`). */
export type SkeletonHintReader = (key: string) => number | string | null;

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

/** La forma de un texto que manda una pista: el largo de cada palabra en centésimas de em, `"510 90 420"`. */
export const SKELETON_SHAPE = /^\d+(?:[ .]\d+)*$/;

/** El relleno de una forma: una palabra por cada largo, con sus puntos. Lo que una palabra redondea lo compensa la siguiente. */
export function fillerShape(shape: string): string {
  let owed = 0;
  const filler = (piece: string): string => {
    const em = Number(piece) / 100 + owed;
    owed = em - Math.max(1, Math.round(em * 4)) / 4;
    return fillerWord(em);
  };
  return shape.split(' ').map((word) => word.split('.').map(filler).join('.')).join(' ');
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
  const known = read(list);
  const count = typeof known === 'number' ? known : null;
  return Array.from({ length: count ?? fallback }, (_, position) => {
    const id = `pending-${list}-${position}`;
    if (count === null || position >= DETAILED_ROWS) return { ...sample, id };
    const fields = Object.entries(sample).map(([field, value]: [string, unknown]) => {
      const hint = read(`${list}:${position}:${field}`);
      if (typeof value === 'string') return [field, value && (hint === null ? '' : typeof hint === 'string' ? fillerShape(hint) : fillerText(hint))];
      if (typeof value === 'number') return [field, typeof hint === 'number' ? hint : 0];
      if (typeof value === 'boolean') return [field, hint === 1];
      return [field, value];
    });
    return { ...(Object.fromEntries(fields) as T), id };
  });
}

let ruler: CanvasRenderingContext2D | null | undefined;
let family = '';

/** El grosor de casi todos los datos de una pantalla, y el de un texto corrido (el cuerpo de un mensaje). */
const DATA_WEIGHT = 500;
export const PROSE_WEIGHT = 400;

/** Cuánto mide un texto en centésimas de em, con la letra de la app. */
function textWidth(text: string, weight: number): number {
  if (ruler === undefined) {
    ruler = typeof CanvasRenderingContext2D === 'undefined' ? null : (document.createElement('canvas').getContext?.('2d') ?? null);
    family = ruler ? getComputedStyle(document.body).fontFamily : '';
  }
  if (ruler) ruler.font = `${weight} 100px ${family}`;
  return Math.round(ruler ? ruler.measureText(text).width : text.length * 55);
}

/**
 * La forma de un texto sin el texto (`SKELETON_SHAPE`): con ella el relleno se parte en los mismos renglones que el real. Los
 * puntos se quedan: hay pantallas que separan por ellos un código (`modulo.accion`).
 */
export function shapeOf(text: string, weight = DATA_WEIGHT): string {
  return text.split(/\s+/).filter(Boolean).map((word) => word.split('.').map((piece) => textWidth(piece, weight)).join('.')).join(' ');
}

/**
 * Las pistas de una lista a partir de sus filas, como las manda el API: cuántas son y, de las primeras, la forma de cada texto
 * (nunca el texto), cada número y cada sí o no. Con lo que la pantalla acaba de cargar, la próxima carga mide lo mismo.
 */
export function hintsOf(list: string, rows: readonly object[]): Record<string, number | string> {
  const hints: Record<string, number | string> = { [list]: rows.length };
  rows.slice(0, DETAILED_ROWS).forEach((row, position) => {
    for (const [field, value] of Object.entries(row) as [string, unknown][]) {
      const key = `${list}:${position}:${field}`;
      if (typeof value === 'string') {
        if (value) hints[key] = shapeOf(value);
      } else if (typeof value === 'number') hints[key] = value;
      else if (typeof value === 'boolean') hints[key] = Number(value);
    }
  });
  return hints;
}
