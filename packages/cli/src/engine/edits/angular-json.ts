import { applyEdits, modify, parse } from 'jsonc-parser';
import type { ParseError } from 'jsonc-parser';

const FORMATTING = { insertSpaces: true, tabSize: 2 } as const;

interface TestTarget {
  options?: { setupFiles?: unknown };
}

/**
 * Registers a file in the `setupFiles` of the test target of the application: it runs before every
 * spec, which is where the test environment gets what the application provides at startup. The file
 * is edited as JSON with comments, so the rest of angular.json keeps its formatting; a file that is
 * already listed is not added twice.
 */
export function addTestSetupFile(text: string, file: string): string {
  const errors: ParseError[] = [];
  const config = parse(text, errors, { allowTrailingComma: true }) as {
    projects?: Record<string, { architect?: { test?: TestTarget } }>;
  };
  if (errors.length > 0) throw new Error('The angular.json file is not valid JSON.');

  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  const test = definition?.architect?.test;
  if (project === undefined || !test) {
    throw new Error('Could not find the "test" target of the application in angular.json.');
  }

  const current = test.options?.setupFiles;
  const files = Array.isArray(current) ? (current as string[]) : [];
  if (files.includes(file)) return text;

  const path = ['projects', project, 'architect', 'test', 'options', 'setupFiles'];
  return applyEdits(
    text,
    modify(text, files.length > 0 ? [...path, -1] : path, files.length > 0 ? file : [file], {
      formattingOptions: FORMATTING,
      isArrayInsertion: files.length > 0,
    }),
  );
}

/** What `ng new` gives the initial bundle: a warning at 500 kB and an error at 1 MB. */
const ANGULAR_INITIAL_BUDGET = { warning: '500kB', error: '1MB' } as const;
/** What a project with the shell and the components needs (ADR-0024): a warning at 1 MB, an error at 2 MB. */
const INITIAL_BUDGET = { warning: '1MB', error: '2MB' } as const;

interface Budget {
  type?: string;
  maximumWarning?: string;
  maximumError?: string;
}

/**
 * Raises the budget of the initial bundle of the production build from the values `ng new` writes
 * (500 kB, 1 MB) to 1 MB and 2 MB, which the shell, the components and the design base need. A budget
 * the developer already changed is left as it is, and so is a file with no initial budget, so running it
 * again changes nothing. The edit keeps the rest of angular.json as it was.
 */
export function raiseInitialBudget(text: string): string {
  const errors: ParseError[] = [];
  const config = parse(text, errors, { allowTrailingComma: true }) as {
    projects?: Record<
      string,
      { architect?: { build?: { configurations?: { production?: { budgets?: Budget[] } } } } }
    >;
  };
  if (errors.length > 0) throw new Error('The angular.json file is not valid JSON.');

  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  const budgets = definition?.architect?.build?.configurations?.production?.budgets;
  const index = budgets?.findIndex((budget) => budget.type === 'initial') ?? -1;
  const initial = budgets?.[index];
  if (
    project === undefined ||
    !initial ||
    initial.maximumWarning !== ANGULAR_INITIAL_BUDGET.warning ||
    initial.maximumError !== ANGULAR_INITIAL_BUDGET.error
  ) {
    return text;
  }

  const path = [
    'projects',
    project,
    'architect',
    'build',
    'configurations',
    'production',
    'budgets',
    index,
  ];
  const once = applyEdits(
    text,
    modify(text, [...path, 'maximumWarning'], INITIAL_BUDGET.warning, {
      formattingOptions: FORMATTING,
    }),
  );
  return applyEdits(
    once,
    modify(once, [...path, 'maximumError'], INITIAL_BUDGET.error, {
      formattingOptions: FORMATTING,
    }),
  );
}

export interface AssetEntry {
  readonly glob: string;
  readonly input: string;
  readonly output?: string;
}

interface BuildOptions {
  assets?: unknown[];
  allowedCommonJsDependencies?: unknown[];
}

/**
 * Adds assets and CommonJS packages to the build target of the application: what a feature needs that is not in
 * `public/` (the worker of pdf.js, copied from `node_modules`) and the packages whose CommonJS build is expected (the
 * ones jsPDF loads), so the build does not warn about them. Entries already there are not added twice, and the rest
 * of angular.json keeps its formatting.
 */
export function addBuildOptions(
  text: string,
  add: { assets?: readonly AssetEntry[]; allowedCommonJsDependencies?: readonly string[] },
): string {
  const errors: ParseError[] = [];
  const config = parse(text, errors, { allowTrailingComma: true }) as {
    projects?: Record<string, { architect?: { build?: { options?: BuildOptions } } }>;
  };
  if (errors.length > 0) throw new Error('The angular.json file is not valid JSON.');
  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  const options = definition?.architect?.build?.options;
  if (project === undefined || !options)
    throw new Error('Could not find the "build" target of the application in angular.json.');

  const base = ['projects', project, 'architect', 'build', 'options'];
  let next = text;
  const append = (
    key: keyof BuildOptions,
    values: readonly unknown[],
    same: (a: unknown, b: unknown) => boolean,
  ): void => {
    const current = (parse(next, [], { allowTrailingComma: true }) as typeof config).projects?.[
      project
    ]?.architect?.build?.options?.[key];
    const list = Array.isArray(current) ? current : [];
    for (const value of values) {
      if (list.some((existing) => same(existing, value))) continue;
      const path = list.length > 0 || Array.isArray(current) ? [...base, key, -1] : [...base, key];
      next = applyEdits(
        next,
        modify(next, path, list.length > 0 || Array.isArray(current) ? value : [value], {
          formattingOptions: FORMATTING,
          isArrayInsertion: path.at(-1) === -1,
        }),
      );
      list.push(value);
    }
  };
  append('assets', add.assets ?? [], (a, b) => JSON.stringify(a) === JSON.stringify(b));
  append('allowedCommonJsDependencies', add.allowedCommonJsDependencies ?? [], (a, b) => a === b);
  return next;
}

/** The port each kind of application is served on, so a backoffice and its store run side by side. */
export const SERVE_PORTS = { backoffice: 4200, storefront: 4201 } as const;

/** The port `ng serve` uses: the one in angular.json, or the 4200 of the Angular CLI. */
export function servePortOf(text: string): number {
  const config = parse(text, [], { allowTrailingComma: true }) as
    | { projects?: Record<string, { architect?: { serve?: { options?: { port?: unknown } } } }> }
    | undefined;
  const port = Object.values(config?.projects ?? {})[0]?.architect?.serve?.options?.port;
  return typeof port === 'number' ? port : SERVE_PORTS.backoffice;
}

/** Sets the port of `ng serve` in the options of the serve target; one the developer already chose is left as it is. */
export function setServePort(text: string, port: number): string {
  const errors: ParseError[] = [];
  const config = parse(text, errors, { allowTrailingComma: true }) as {
    projects?: Record<string, { architect?: { serve?: { options?: { port?: number } } } }>;
  };
  if (errors.length > 0) throw new Error('The angular.json file is not valid JSON.');
  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  const serve = definition?.architect?.serve;
  if (project === undefined || !serve || serve.options?.port !== undefined) return text;
  return applyEdits(
    text,
    modify(text, ['projects', project, 'architect', 'serve', 'options', 'port'], port, {
      formattingOptions: FORMATTING,
    }),
  );
}

/** The budgets of a backoffice or a store, over the ones of the design base or of `ng new`. */
const APPLICATION_BUDGETS: Readonly<
  Record<string, { from: readonly string[]; warning: string; error: string }>
> = {
  initial: { from: ['1MB/2MB', '500kB/1MB'], warning: '1.3MB', error: '2MB' },
  anyComponentStyle: { from: ['4kB/8kB'], warning: '7kB', error: '8kB' },
};

/**
 * Gives the production build the budgets the complete applications were measured with. A budget the developer
 * already changed is left as it is.
 */
export function setApplicationBudgets(text: string): string {
  const errors: ParseError[] = [];
  const config = parse(text, errors, { allowTrailingComma: true }) as {
    projects?: Record<
      string,
      { architect?: { build?: { configurations?: { production?: { budgets?: Budget[] } } } } }
    >;
  };
  if (errors.length > 0) throw new Error('The angular.json file is not valid JSON.');
  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  const budgets = definition?.architect?.build?.configurations?.production?.budgets ?? [];
  let result = text;
  for (const [index, budget] of budgets.entries()) {
    const wanted = APPLICATION_BUDGETS[budget.type ?? ''];
    if (
      project === undefined ||
      !wanted?.from.includes(`${budget.maximumWarning}/${budget.maximumError}`)
    )
      continue;
    const path = [
      'projects',
      project,
      'architect',
      'build',
      'configurations',
      'production',
      'budgets',
      index,
    ];
    for (const [key, value] of [
      ['maximumWarning', wanted.warning],
      ['maximumError', wanted.error],
    ] as const) {
      result = applyEdits(
        result,
        modify(result, [...path, key], value, { formattingOptions: FORMATTING }),
      );
    }
  }
  return result;
}
