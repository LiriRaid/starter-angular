import { sampleImage } from '@shared/data/sample-image';
import { slugify } from '@shared/utils/slugify';
import type { StoreProduct } from '@shared/store-sections/store-products';

type Sample = readonly [name: string, price: number, brand: string, category: string, type: string, sizes: readonly (readonly [string, number])[]];

const ONE = [['Única', 8]] as const;
const SIZES = (s: number, m: number, l: number) => [['Chica', s], ['Mediana', m], ['Grande', l]] as const;

const SAMPLES: readonly Sample[] = [
  ['Taza de cerámica', 18, 'Taller', 'Hogar', 'Taza', ONE],
  ['Mochila urbana', 64, 'Norte', 'Accesorios', 'Mochila', [['Negra', 4], ['Arena', 2]]],
  ['Lámpara de escritorio', 45, 'Brisa', 'Hogar', 'Lámpara', ONE],
  ['Libreta A5', 12, 'Taller', 'Papelería', 'Libreta', [['Lisa', 10], ['Rayada', 0]]],
  ['Botella térmica', 28, 'Norte', 'Accesorios', 'Botella', SIZES(6, 3, 0)],
  ['Vela aromática', 22, 'Brisa', 'Hogar', 'Vela', ONE],
  ['Cartera de cuero', 58, 'Taller', 'Accesorios', 'Cartera', [['Café', 3], ['Negra', 1]]],
  ['Agenda semanal', 16, 'Taller', 'Papelería', 'Libreta', ONE],
  ['Maceta de barro', 24, 'Brisa', 'Hogar', 'Maceta', SIZES(5, 4, 2)],
  ['Audífonos inalámbricos', 79, 'Pulso', 'Tecnología', 'Audio', ONE],
  ['Cargador portátil', 35, 'Pulso', 'Tecnología', 'Cargador', [['10 000 mAh', 7], ['20 000 mAh', 3]]],
  ['Bolso de playa', 39, 'Norte', 'Accesorios', 'Bolso', ONE],
];

/**
 * El catálogo de ejemplo de la tienda, con fotos dibujadas en el momento. Cada llamada da una copia nueva: lo que se
 * venda en una sesión no toca los datos de las pruebas. Reemplázalo por tus productos cuando conectes tu API.
 */
export function sampleProducts(): StoreProduct[] {
  return SAMPLES.map(([name, price, brand, category, type, sizes], index) => ({
    id: `p-${String(index + 1).padStart(2, '0')}`,
    slug: slugify(name),
    name,
    description: `${name} de ${brand}: un producto de ejemplo para ver cómo se dibuja la ficha. Cámbialo por los tuyos.`,
    price,
    brand,
    category,
    type,
    images: sizes.map((_, photo) => sampleImage((index * 47 + photo * 25) % 360, name)),
    featured: index % 3 === 0,
    likes: (index * 7) % 23,
    createdAt: new Date(Date.UTC(2026, 0, 28 - index)).toISOString(),
    sizes: sizes.map(([size, stock]) => ({ size, stock })),
  }));
}
