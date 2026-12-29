/** La cara de un contacto sin foto: sus iniciales sobre un color que siempre es el mismo para ese nombre. */
/** Primer nombre y primer apellido: «Gonzalo Luis Castro Fuentes» → «GC». Con dos palabras, las dos. */
export function initials(name: string): string {
  const words = name.trim().split(/\s+/);
  const chosen = words.length > 2 ? [words[0]!, words[2]!] : words;
  return chosen.map((word) => word.charAt(0)).join('').toUpperCase();
}

/** Las iniciales de un negocio o un proyecto: «mi-tienda» o «Mi Tienda» → «MT»; de una sola palabra, sus dos primeras letras. */
export function brandInitials(name: string): string {
  const words = name.split(/[\s._-]+/).filter(Boolean);
  return (words.length > 1 ? words[0]!.charAt(0) + words[1]!.charAt(0) : (words[0] ?? '').slice(0, 2)).toUpperCase();
}

const COLORS = ['#dc2626', '#7c3aed', '#0369a1', '#047857', '#b45309', '#be185d'];

export function avatarColor(name: string): string {
  let sum = 0;
  for (const char of name.trim().toLowerCase()) sum = (sum + char.charCodeAt(0)) % COLORS.length;
  return COLORS[sum]!;
}
