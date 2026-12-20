import { readdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { COMPONENTS } from '../engine/components/manifest.js';
import {
  ALL_COMPONENT_IDS,
  BACKOFFICE_COMPONENT_IDS,
  ECOMMERCE_EDITOR_COMPONENT_IDS,
  ESSENTIAL_COMPONENT_IDS,
  EXTRA_COMPONENT_IDS,
  componentIdsOf,
  componentSetForProject,
  normalizeComponents,
} from './components.js';

async function templateFilesUnder(directory: string): Promise<string[]> {
  const entries = await readdir(directory, { withFileTypes: true });
  const nested = await Promise.all(
    entries.map((entry) => {
      const path = join(directory, entry.name);
      return entry.isDirectory()
        ? templateFilesUnder(path)
        : entry.isFile() && entry.name.endsWith('.tpl')
          ? Promise.resolve([path])
          : Promise.resolve([]);
    }),
  );
  return nested.flat();
}

describe('component ids', () => {
  it('has the 16 essential components and the 14 more of the full collection', () => {
    expect(ESSENTIAL_COMPONENT_IDS).toHaveLength(16);
    expect(EXTRA_COMPONENT_IDS).toHaveLength(14);
    expect(ALL_COMPONENT_IDS).toEqual([...ESSENTIAL_COMPONENT_IDS, ...EXTRA_COMPONENT_IDS]);
  });

  it('gives a backoffice every component but the ones of a store', () => {
    expect(BACKOFFICE_COMPONENT_IDS).toHaveLength(28);
    const left = ALL_COMPONENT_IDS.filter((id) => !BACKOFFICE_COMPONENT_IDS.includes(id));
    expect(left).toEqual(['timeline', 'site-header']);
    expect(BACKOFFICE_COMPONENT_IDS).toContain('carousel');
  });

  it('is exactly what the manifest of the engine can generate', () => {
    expect([...ALL_COMPONENT_IDS].sort()).toEqual(COMPONENTS.map(({ id }) => id).sort());
  });
});

describe('normalizeComponents', () => {
  it('records the essential ids, in any order, as the essential collection', () => {
    expect(normalizeComponents([...ESSENTIAL_COMPONENT_IDS].reverse())).toEqual({
      components: 'recommended',
    });
  });

  it('records every id as all the components', () => {
    expect(normalizeComponents(ALL_COMPONENT_IDS)).toEqual({ components: 'all' });
  });

  it('records every id but the ones of a store as the backoffice components', () => {
    expect(normalizeComponents([...BACKOFFICE_COMPONENT_IDS].reverse())).toEqual({
      components: 'backoffice',
    });
  });

  it('records an empty list as none', () => {
    expect(normalizeComponents([])).toEqual({ components: 'none' });
  });

  it('records anything else as a custom selection, without repeats', () => {
    expect(normalizeComponents(['modal', 'button', 'modal'])).toEqual({
      components: 'custom',
      componentList: ['modal', 'button'],
    });
    expect(normalizeComponents(ESSENTIAL_COMPONENT_IDS.slice(1))).toMatchObject({
      components: 'custom',
    });
  });
});

describe('componentIdsOf', () => {
  it('gives the ids of every kind of choice', () => {
    expect(componentIdsOf({ components: 'none' })).toEqual([]);
    expect(componentIdsOf({ components: 'recommended' })).toEqual(ESSENTIAL_COMPONENT_IDS);
    expect(componentIdsOf({ components: 'backoffice' })).toEqual(BACKOFFICE_COMPONENT_IDS);
    expect(componentIdsOf({ components: 'all' })).toEqual(ALL_COMPONENT_IDS);
    expect(componentIdsOf({ components: 'custom', componentList: ['table'] })).toEqual(['table']);
  });
});

describe('componentSetForProject', () => {
  it('keeps the Ecommerce editor functional when no optional components are selected', () => {
    expect(componentSetForProject({ components: 'none' }, 'ecommerce')).toEqual(
      ECOMMERCE_EDITOR_COMPONENT_IDS,
    );
  });

  it('adds required editor components to a partial selection without duplicates', () => {
    const selected = ['button', 'table'];
    expect(
      componentSetForProject({ components: 'custom', componentList: selected }, 'ecommerce'),
    ).toEqual([...new Set([...selected, ...ECOMMERCE_EDITOR_COMPONENT_IDS])]);
  });

  it('includes every native component imported by the Ecommerce editor and section templates', async () => {
    const blueprints = fileURLToPath(new URL('../../../../blueprints/', import.meta.url));
    const componentOfExport = new Map(
      COMPONENTS.flatMap((component) =>
        component.exports.flatMap(({ names }) =>
          names.map((name) => [name.replace(/^type /, ''), component.id] as const),
        ),
      ),
    );
    const files = (
      await Promise.all(
        ['store-design', 'store-sections'].map((profile) =>
          templateFilesUnder(join(blueprints, profile)),
        ),
      )
    ).flat();

    for (const file of files) {
      const source = await readFile(file, 'utf8');
      for (const [, imported] of source.matchAll(
        /import\s*\{([^}]+)\}\s*from\s*['"]@shared\/components['"]/gs,
      )) {
        for (const specifier of (imported ?? '').split(',')) {
          const name = specifier
            .trim()
            .replace(/^type\s+/, '')
            .replace(/\s+as\s+\w+$/, '');
          const id = componentOfExport.get(name);
          if (id) expect(ECOMMERCE_EDITOR_COMPONENT_IDS, `${file}: ${name}`).toContain(id);
        }
      }
    }
  });

  it('does not expand a regular backoffice selection or the full collection', () => {
    expect(componentSetForProject({ components: 'none' }, 'backoffice')).toEqual([]);
    expect(componentSetForProject({ components: 'all' }, 'ecommerce')).toBe('all');
  });
});
