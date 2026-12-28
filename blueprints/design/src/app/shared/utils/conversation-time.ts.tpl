/** El mismo nombre como dirección: «Gonzalo Castro» → «gonzalo-castro». */
export const slugOf = (name: string): string =>
  name.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 60);

const MONTHS = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
const day = (date: Date): number => new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();

/** El rótulo que separa los días de un hilo: «Hoy», «Ayer», «22 de diciembre» (con el año si es otro). */
export function dayLabel(iso: string, now = new Date()): string {
  const date = new Date(iso);
  const ago = Math.round((day(now) - day(date)) / 86_400_000);
  if (ago === 0) return 'Hoy';
  if (ago === 1) return 'Ayer';
  return `${date.getDate()} de ${MONTHS[date.getMonth()]}${date.getFullYear() === now.getFullYear() ? '' : ` de ${date.getFullYear()}`}`;
}

/** Cuánto hace de un mensaje, en corto. */
export function timeAgo(iso: string, now = Date.now()): string {
  const minutes = Math.floor((now - new Date(iso).getTime()) / 60_000);
  if (minutes < 1) return 'Ahora';
  if (minutes < 60) return `Hace ${minutes} min`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `Hace ${hours} h`;
  const days = Math.floor(hours / 24);
  return days === 1 ? 'Hace 1 día' : `Hace ${days} días`;
}

/** Un contador que corre: «1 d 21 h 41 min 16 s». */
export function elapsedLabel(iso: string, now = Date.now()): string {
  let seconds = Math.max(0, Math.floor((now - new Date(iso).getTime()) / 1000));
  const parts: string[] = [];
  for (const [size, unit] of [[86_400, 'd'], [3600, 'h'], [60, 'min']] as const) {
    const amount = Math.floor(seconds / size);
    seconds -= amount * size;
    if (amount || parts.length) parts.push(`${amount} ${unit}`);
  }
  return [...parts, `${seconds} s`].join(' ');
}

/** La dirección de cada conversación por el nombre de quien escribe; a los repetidos se les suma un trozo de su clave. */
export function slugsByKey(rows: readonly { readonly key: string; readonly name: string }[]): ReadonlyMap<string, string> {
  const taken = new Set<string>();
  const slugs = new Map<string, string>();
  for (const { key, name } of rows) {
    const base = slugOf(name) || 'conversacion';
    const slug = taken.has(base) ? `${base}-${slugOf(key).slice(0, 6)}` : base;
    taken.add(slug);
    slugs.set(key, slug);
  }
  return slugs;
}

const LONG_DAY = new Intl.DateTimeFormat('es', { day: 'numeric', month: 'long', year: 'numeric' });
const CLOCK = new Intl.DateTimeFormat('es', { hour: 'numeric', minute: '2-digit', second: '2-digit', hour12: true });

/** «22 de diciembre de 2026 a las 1:23:02 p. m.»: lo que dice la hora de un mensaje al pasar por encima. */
export function fullTimestamp(iso: string): string {
  const date = new Date(iso);
  return `${LONG_DAY.format(date)} a las ${CLOCK.format(date)}`;
}
