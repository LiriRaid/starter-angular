/**
 * Un texto como fragmento apto para direcciones: sin acentos, en minúsculas y cada tira de otros caracteres
 * replaced by one hyphen ("Café del Mar!" becomes "cafe-del-mar").
 */
export function slugify(value: string): string {
  return value
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}
