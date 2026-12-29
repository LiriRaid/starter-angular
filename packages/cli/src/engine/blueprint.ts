import { mkdir, readFile, readdir, writeFile } from 'node:fs/promises';
import { dirname, join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import type { Language } from '../config/schema.js';
import { RuntimeError } from '../errors.js';
import { pathExists } from './fs.js';
import { catalogFor, translate } from './translate.js';

/**
 * Template files shipped with the CLI. `pnpm build` and the test run copy the repository's
 * `blueprints/` folder here, so this one path is valid from `src/` and from `dist/`.
 */
export const BLUEPRINTS_ROOT = fileURLToPath(new URL('../../blueprints/', import.meta.url));

const TEMPLATE_SUFFIX = '.tpl';
/** Files a blueprint ships as they are, without reading them as text. */
const BINARY = /\.(?:woff2?|ttf|otf|png|jpe?g|webp|gif|ico|mp3)$/i;
const PLACEHOLDER = /__([A-Z][A-Z_]*)__/g;

export type BlueprintVariables = Readonly<Record<string, string>>;

export interface CopyBlueprintOptions {
  /** Folder that mirrors the project tree. */
  source: string;
  /** The generated project. */
  target: string;
  variables: BlueprintVariables;
  /** The language of the project; the templates are written in Spanish. */
  language: Language;
  /** Project files (forward slashes) that may be replaced; any other collision is an error. */
  overwrite?: readonly string[];
  /** Rewrites the text of each template before its placeholders are filled, for a blueprint that is generated for a subset of its parts. */
  transform?: (text: string, file: string) => string;
  /** Project files (forward slashes) of the blueprint that are not written: what the project already has its own version of. */
  exclude?: readonly string[];
}

/**
 * Replaces `__NAME__` placeholders. Angular's `{{ }}` interpolation is untouched, and a placeholder
 * without a value fails instead of leaking into a generated project.
 */
export function renderTemplate(text: string, variables: BlueprintVariables): string {
  return text.replace(PLACEHOLDER, (placeholder, key: string) => {
    const value = variables[key];
    if (value === undefined) {
      throw new RuntimeError(
        `The blueprint uses the placeholder ${placeholder} but it has no value.`,
      );
    }
    return value;
  });
}

/** Every file below `directory`, relative to it, with forward slashes, sorted. */
export async function listBlueprintFiles(directory: string): Promise<string[]> {
  const entries = await readdir(directory, { recursive: true, withFileTypes: true });
  return entries
    .filter((entry) => entry.isFile())
    .map((entry) => relative(directory, join(entry.parentPath, entry.name)).split(sep).join('/'))
    .sort();
}

/** The file of a blueprint as the project gets it: a template loses its `.tpl` suffix. */
const targetOf = (file: string): string =>
  file.endsWith(TEMPLATE_SUFFIX) ? file.slice(0, -TEMPLATE_SUFFIX.length) : file;

/** The project paths a blueprint writes, sorted; what `--dry-run` shows without copying anything. */
export async function blueprintTargets(directory: string): Promise<string[]> {
  return (await listBlueprintFiles(directory)).map(targetOf).sort();
}

/**
 * Copies a blueprint into a project and returns the project paths it wrote. Nothing is written
 * when any destination already exists and is not in `overwrite`.
 */
export async function copyBlueprint(options: CopyBlueprintOptions): Promise<string[]> {
  const { source, target, variables, overwrite = [], transform, exclude = [] } = options;
  const files = (await listBlueprintFiles(source))
    .map((file) => ({ from: file, to: targetOf(file) }))
    .filter(({ to }) => !exclude.includes(to));

  const collisions: string[] = [];
  for (const { to } of files) {
    if (!overwrite.includes(to) && (await pathExists(join(target, to)))) collisions.push(to);
  }
  if (collisions.length > 0) {
    throw new RuntimeError(
      `The blueprint would overwrite existing files: ${collisions.join(', ')}.`,
    );
  }

  const catalog = await catalogFor(BLUEPRINTS_ROOT, source, options.language);
  for (const { from, to } of files) {
    await mkdir(dirname(join(target, to)), { recursive: true });
    // Fonts and pictures are copied byte for byte: only text goes through the placeholders.
    if (BINARY.test(from)) {
      await writeFile(join(target, to), await readFile(join(source, from)));
      continue;
    }
    const text = translate(await readFile(join(source, from), 'utf8'), catalog);
    await writeFile(
      join(target, to),
      renderTemplate(transform ? transform(text, to) : text, variables),
    );
  }
  return files.map(({ to }) => to).sort();
}
