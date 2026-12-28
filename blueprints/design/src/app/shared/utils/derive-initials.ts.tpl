/**
 * Las iniciales de una persona sin foto: primer nombre y primer apellido («Gonzalo Luis Castro Fuentes» → «GC»).
 * Con dos palabras, las dos; con una sola, sus dos primeras letras. Es la única regla de la app: el avatar, los chats y
 * los selectores dicen las mismas iniciales para la misma persona.
 */
export const deriveInitials = (name: string): string => {
  const words = name.trim().split(/\s+/).filter(Boolean);
  if (words.length === 0) return '';
  if (words.length === 1) return words[0].slice(0, 2).toUpperCase();
  const surname = words.length > 2 ? words[2] : words[1];
  return `${words[0][0]}${surname[0]}`.toUpperCase();
};
