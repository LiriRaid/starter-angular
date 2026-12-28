/** El Worker firma un enlace nuevo en cada lectura: se conserva el primero para que el avatar no se vuelva a descargar. */
const KEEP_MS = 50 * 60 * 1000;
const kept = new Map<string, { readonly url: string; readonly at: number }>();

export function keepPhoto<T extends { readonly photo?: string | null }>(row: T): T {
  if (!row.photo) return row;
  const file = row.photo.split('?', 1)[0]!;
  const known = kept.get(file);
  if (known && Date.now() - known.at < KEEP_MS) return { ...row, photo: known.url };
  kept.set(file, { url: row.photo, at: Date.now() });
  return row;
}
