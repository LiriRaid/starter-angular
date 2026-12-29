import { readFile } from 'node:fs/promises';
import { join, relative, sep } from 'node:path';
import type { Language } from '../config/schema.js';

/** The translations of one blueprint: a line of a template, without its indentation, to that line in the other language. */
export type Catalog = Readonly<Record<string, string>>;

/** The folder of the blueprints that holds the translations, one JSON file per language and blueprint. */
export const TRANSLATIONS_FOLDER = 'i18n';

/** The text of one of the two languages of a generated project (ADR-0037). */
export const localized = <T>(language: Language, spanish: T, english: T): T =>
  language === 'en' ? english : spanish;

/**
 * The templates are written in Spanish; another language has a catalog per blueprint, named after the
 * first folder of `source` below `root`. A blueprint without one, or a folder outside `root`, has nothing
 * to translate.
 */
export async function catalogFor(
  root: string,
  source: string,
  language: Language,
): Promise<Catalog> {
  if (language === 'es') return {};
  const [blueprint] = relative(root, source).split(sep);
  if (!blueprint || blueprint === '..') return {};
  const path = join(root, TRANSLATIONS_FOLDER, language, `${blueprint}.json`);
  const text = await readFile(path, 'utf8').catch((error: NodeJS.ErrnoException) => {
    // No catalog means nothing to translate; one that cannot be read must not pass for that.
    if (error.code === 'ENOENT') return undefined;
    throw error;
  });
  return text === undefined ? {} : (JSON.parse(text) as Catalog);
}

/** Replaces every line the catalog knows, keeping its indentation and line ending. */
export function translate(text: string, catalog: Catalog): string {
  return text
    .split('\n')
    .map((line) => {
      const [, indent = '', content = '', end = ''] = /^(\s*)(.*?)(\s*)$/.exec(line) ?? [];
      const translation = Object.hasOwn(catalog, content) ? catalog[content] : undefined;
      return translation === undefined ? line : `${indent}${translation}${end}`;
    })
    .join('\n');
}
