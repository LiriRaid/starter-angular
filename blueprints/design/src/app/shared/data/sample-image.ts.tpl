/**
 * Una imagen de ejemplo dibujada en el momento (un degradado con un texto), para los datos de ejemplo y las secciones
 * de muestra: no depende de ningún servidor de imágenes. Con `width` y `height` cambia su forma. Reemplázala por tus fotos
 * reales.
 */
export function sampleImage(hue: number, label: string, width = 800, height = 600): string {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="hsl(${hue} 70% 62%)"/><stop offset="1" stop-color="hsl(${(hue + 40) % 360} 65% 38%)"/></linearGradient></defs><rect width="${width}" height="${height}" fill="url(#g)"/><text x="${width / 2}" y="${height / 2 + 15}" font-family="sans-serif" font-size="44" fill="#fff" text-anchor="middle">${label}</text></svg>`;
  return `data:image/svg+xml;utf8,${encodeURIComponent(svg)}`;
}
