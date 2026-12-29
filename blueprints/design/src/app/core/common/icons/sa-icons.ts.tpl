export interface SaSvg {
  name: string;
  url: string;
  /** Teñido con el color primario en lugar de seguir `currentColor`. */
  colored?: boolean;
}

/**
 * Archivos SVG locales que `sa-icon` dibuja por nombre, junto a los de Lucide. Pon los archivos en
 * `public/assets/svg/` y registra cada uno aquí: `{ name: 'Logo', url: 'assets/svg/logo.svg' }`.
 */
export const SaIconsSVG: SaSvg[] = [
  // La marca de GitHub (Lucide ya no trae marcas): la usa el enlace al repositorio del Inicio.
  { name: 'GitHub', url: 'assets/svg/github.svg' },
];
