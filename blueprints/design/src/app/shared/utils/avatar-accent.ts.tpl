import { PREVIEW_ACCENTS } from '@shared/data/accent-palette';

/**
 * Fondo de los avatares sin foto. El color se obtiene de un id o un nombre (`accentFor`) para que
 * la misma persona tenga siempre el mismo: mantén aquí la única fuente de verdad, o la misma
 * persona acaba con un color distinto según la pantalla.
 */
export const AVATAR_ACCENTS = PREVIEW_ACCENTS;

function hashString(value: string): number {
  let hash = 0;
  for (let i = 0; i < value.length; i++) {
    hash = (hash << 5) - hash + value.charCodeAt(i);
    hash |= 0;
  }
  return Math.abs(hash);
}

export function accentFor(seed: string): string {
  return AVATAR_ACCENTS[hashString(seed) % AVATAR_ACCENTS.length];
}
