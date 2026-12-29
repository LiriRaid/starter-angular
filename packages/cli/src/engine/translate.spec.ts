import { mkdir, mkdtemp, readdir, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, relative } from 'node:path';

import { beforeAll, describe, expect, it } from 'vitest';

import { BLUEPRINTS_ROOT } from './blueprint.js';
import { TRANSLATIONS_FOLDER, catalogFor, translate, type Catalog } from './translate.js';

/** Files that are not text: images, fonts, sounds and licences. */
const NOT_TEXT = /\.(woff2?|png|jpe?g|webp|gif|ico|mp3|ttf|otf|svg)$|OFL|LICENSE/i;

/** The table of phone countries: its names are those of each country. */
const COUNTRIES = /phone-countries/;

/** Names of people and places, and test data about accents: they are the same in both languages. */
const PROPER =
  /López|Méndez|Lucía|Ríos|Sebastián|Suárez|Sofía|Ramírez|Tomás|Gómez|Pérez|Díaz|María|José|Andrés|Niño|Nino|Flores|Costa Rica|Café del Mar|cafe-del-mar|Ñandú|Réunion|Barthélemy|Ána|Ñ\.|WÉNT|blóuse/g;

/** Addresses of earlier versions, in Spanish, that the store still understands. */
const LEGACY =
  /\/(tienda|tiendas|nosotros|novedades)\b|\b(Inicio|Tienda|Nosotros|Novedades): |\bpedido\b/;

/** Code that reads as a Spanish word: an element called `el`, the initials «AL» and the Redis command. */
const CODE =
  /\bel(?=\??\.|\(\)|[),:]| =| [}]| as )|(?<=\(|const |\(!)el\b|(anchor|textarea)El\b|\bdel\b(?=\()|`DEL |'AL'/g;

const SPANISH_LETTERS = /[áéíóúñ¿¡«»]/i;

const SPANISH_WORDS = new Set(
  `el la los las una unos unas que del por para con sin su sus al como más ya cada desde hasta cuando donde entre sobre
  este esta estos todos hay pero sigue queda deja pone tiene lleva otra otro también aunque mientras hoy ayer inicio
  cerrar guardar cancelar borrar quitar agregar editar abrir buscar enviar subir volver nuevo nueva nombre correo
  usuario usuarios pedido pedidos producto productos tienda cuenta carrito precio marca tipo fecha hora lunes martes
  jueves viernes domingo cliente clientes venta ventas permiso estado activo acceso mensaje mensajes soporte aviso
  avisos inventario reporte resumen ayuda listo falta revisa prueba ejemplo muestra portada ofertas novedades nosotros
  contacto envio comprobante direccion ciudad telefono apellido entrar salir siguiente anterior pagina filas columnas
  todas ninguno claro oscuro tema fuente texto imagen foto archivo carpeta enlace boton lista tabla tarjeta titulo
  detalle cantidad unidades vender vendido agotado disponible pendiente aprobado rechazado enviado recibido entregado
  abierto cerrado nota respuesta pregunta equipo negocio empresa sitio enlaces redes boletin suscribir apariencia
  preferencias secciones cambios cambiar crear historial detalles`.split(/\s+/),
);

/** Words that only an English comment, document or test name would use. */
const ENGLISH =
  /(?<![\w.$/#@-])(the|and|with|that|this|are|from|of|for|when|which|its|their|your|you|not|has|have|every|each|what|where|does|into|them|they|it|be|an|by|to|is|or|on|in|as)(?![\w(:=/-])/gi;
const SPANISH_SMALL =
  /(?<![\w.$/#-])(el|la|los|las|una|un|que|del|por|para|con|sin|se|su|sus|al|como|más|ya|cada|desde|hasta|cuando|donde|entre|sobre|este|esta|estos|todo|todos|hay|solo|pero|de|y|o|lo|no|es|en|si)(?![\w(:=/-])/gi;

interface Source {
  readonly blueprint: string;
  readonly file: string;
  readonly lines: readonly string[];
}

let sources: Source[] = [];
const catalogs = new Map<string, Catalog>();

beforeAll(async () => {
  const entries = await readdir(BLUEPRINTS_ROOT, { recursive: true, withFileTypes: true });
  const files = entries
    .filter((entry) => entry.isFile())
    .map((entry) =>
      relative(BLUEPRINTS_ROOT, join(entry.parentPath, entry.name)).replaceAll('\\', '/'),
    )
    .filter((file) => !file.startsWith(`${TRANSLATIONS_FOLDER}/`) && !NOT_TEXT.test(file));
  sources = await Promise.all(
    files.map(async (file) => ({
      blueprint: file.slice(0, file.indexOf('/')),
      file,
      lines: (await readFile(join(BLUEPRINTS_ROOT, file), 'utf8')).split(/\r?\n/),
    })),
  );
  const folder = join(BLUEPRINTS_ROOT, TRANSLATIONS_FOLDER, 'en');
  for (const name of await readdir(folder)) {
    const text = await readFile(join(folder, name), 'utf8');
    catalogs.set(name.replace(/\.json$/, ''), JSON.parse(text) as Catalog);
  }
});

/** The words of a line, also those inside a camelCase name. */
const words = (line: string): string[] =>
  line
    .replace(/([a-z])([A-Z])/g, '$1 $2')
    .toLowerCase()
    .match(/[a-záéíóúñ]+/g) ?? [];

function looksSpanish(line: string): boolean {
  const text = line.replace(PROPER, '').replace(CODE, ' ');
  if (LEGACY.test(text)) return false;
  return SPANISH_LETTERS.test(text) || words(text).some((word) => SPANISH_WORDS.has(word));
}

/** The prose of a line of a Spanish source: a test name, a line of a document or a comment. */
function proseOf(line: string, document: boolean): string {
  const testName = /^\s*(?:it|describe)(?:\.\w+)*\(\s*(['"`])((?:\\.|(?!\1).)*)\1/.exec(line);
  if (testName) return testName[2] ?? '';
  const trimmed = line.trim();
  if (document) return trimmed;
  const comment = /^(\/\/|\/\*|\*|<!--)|(?<!:)\/\/ |\/\*\*? |<!-- /.exec(trimmed);
  return comment ? trimmed.slice(comment.index) : '';
}

describe('catalogFor', () => {
  it('has nothing to translate without a catalog, and fails when one cannot be read', async () => {
    const root = await mkdtemp(join(tmpdir(), 'sa-catalog-'));
    try {
      await expect(catalogFor(root, join(root, 'design'), 'en')).resolves.toEqual({});
      // A folder where the file goes: reading it fails with something other than «not found».
      await mkdir(join(root, TRANSLATIONS_FOLDER, 'en', 'design.json'), { recursive: true });
      await expect(catalogFor(root, join(root, 'design'), 'en')).rejects.toThrow();
    } finally {
      await rm(root, { recursive: true, force: true });
    }
  });
});

describe('translations of the blueprints', () => {
  it('has no translation of a line that no blueprint has any more', () => {
    const stale: string[] = [];
    for (const [blueprint, catalog] of catalogs) {
      const present = new Set(
        sources
          .filter((source) => source.blueprint === blueprint)
          .flatMap((source) => source.lines.map((line) => line.trim())),
      );
      stale.push(
        ...Object.keys(catalog)
          .filter((line) => !present.has(line))
          .map((line) => `${blueprint}: ${line}`),
      );
    }
    expect(stale).toEqual([]);
  });

  it('leaves nothing in Spanish in the English version', () => {
    const left = sources
      .filter((source) => !COUNTRIES.test(source.file))
      .flatMap(({ blueprint, file, lines }) =>
        translate(lines.join('\n'), catalogs.get(blueprint) ?? {})
          .split('\n')
          .flatMap((line, index) =>
            looksSpanish(line) ? [`${file}:${index + 1}: ${line.trim()}`] : [],
          ),
      );
    expect(left).toEqual([]);
  });

  it('leaves no comment, document or test name in English in the Spanish version', () => {
    const left = sources
      .filter((source) => !COUNTRIES.test(source.file))
      .flatMap(({ file, lines }) => {
        let fenced = false;
        return lines.flatMap((line, index) => {
          const document = file.endsWith('.md');
          if (document && line.trim().startsWith('```')) fenced = !fenced;
          // Quoted names, code and links are the same in both languages.
          const prose = proseOf(line, document && !fenced).replace(
            /`[^`]*`|«[^»]*»|"[^"]*"|“[^”]*”|_[^_]+_|\*\*[^*]+\*\*|\]\([^)]*\)/g,
            ' ',
          );
          const english = prose.match(ENGLISH)?.length ?? 0;
          const spanish = prose.match(SPANISH_SMALL)?.length ?? 0;
          return english >= 2 && english > spanish ? [`${file}:${index + 1}: ${line.trim()}`] : [];
        });
      });
    expect(left).toEqual([]);
  });
});
