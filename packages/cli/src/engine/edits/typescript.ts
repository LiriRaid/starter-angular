import { IndentationText, Node, Project, QuoteKind, Scope, SyntaxKind, Writers } from 'ts-morph';
import type { ArrayLiteralExpression, ObjectLiteralExpression, SourceFile } from 'ts-morph';

/**
 * Edits to generated TypeScript files. Every function takes the file's text and returns the new
 * text, working on the syntax tree so that formatting and comments the user already has survive and
 * so that a file whose shape is not the expected one fails loudly instead of being half-edited.
 */

export interface RouteSpec {
  path: string;
  pathMatch?: 'full' | 'prefix';
  redirectTo?: string;
  /** Lazy-loads the routes array exported as `exportName` from `file`. */
  lazy?: { file: string; exportName: string };
}

export interface ImportSpec {
  module: string;
  /** Named imports the file must have from `module`. */
  names: readonly string[];
}

const ROUTER_MODULE = '@angular/router';

let project: Project | undefined;

/** One in-memory project is reused: creating it loads the TypeScript compiler. */
export function parseSource(source: string): SourceFile {
  project ??= new Project({
    useInMemoryFileSystem: true,
    skipLoadingLibFiles: true,
    manipulationSettings: {
      quoteKind: QuoteKind.Single,
      indentationText: IndentationText.TwoSpaces,
    },
  });
  return project.createSourceFile('source.ts', source, { overwrite: true });
}

/** Imports `feature` from `@angular/router` and passes `feature()` to `provideRouter(...)`. */
export function addRouterFeature(source: string, feature: string): string {
  return addCallArgument(source, 'provideRouter', `${feature}()`, [
    { module: ROUTER_MODULE, names: [feature] },
  ]);
}

/**
 * Passes `expression` (for example `withEventReplay()`) to the call `callName(...)` and adds the
 * imports it needs. An argument that starts like the expression (same function name) is already
 * there and is left alone.
 */
export function addCallArgument(
  source: string,
  callName: string,
  expression: string,
  imports: readonly ImportSpec[],
): string {
  const file = parseSource(source);
  const call = file
    .getDescendantsOfKind(SyntaxKind.CallExpression)
    .find((candidate) => candidate.getExpression().getText() === callName);
  if (!call) throw new Error(`Could not find a ${callName}(...) call to add ${expression} to.`);

  const head = expression.slice(0, expression.indexOf('(') + 1);
  if (!call.getArguments().some((argument) => argument.getText().startsWith(head))) {
    call.addArgument(expression);
  }
  for (const spec of imports) addNamedImports(file, spec);
  return file.getFullText();
}

/** The object passed to `@Component({ ... })` on `className`. */
export function componentMetadata(file: SourceFile, className: string): ObjectLiteralExpression {
  const declaration = file.getClass(className);
  if (!declaration) throw new Error(`Could not find the class "${className}".`);
  const metadata = declaration
    .getDecorator('Component')
    ?.getArguments()[0]
    ?.asKind(SyntaxKind.ObjectLiteralExpression);
  if (!metadata) throw new Error(`The class "${className}" has no @Component({ ... }) metadata.`);
  return metadata;
}

/** Adds `name` to the `imports` of the `@Component` of `className`, importing it from `module`. */
export function addComponentImport(
  source: string,
  className: string,
  name: string,
  module: string,
): string {
  const file = parseSource(source);
  const metadata = componentMetadata(file, className);

  const array = metadata
    .getProperty('imports')
    ?.asKind(SyntaxKind.PropertyAssignment)
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  if (!array) {
    metadata.addPropertyAssignment({ name: 'imports', initializer: `[${name}]` });
  } else if (!array.getElements().some((element) => element.getText() === name)) {
    array.addElement(name);
  }
  addNamedImports(file, { module, names: [name] });
  return file.getFullText();
}

/** What the root component draws after its outlet: the toasts, loaded with the first one. */
export const TOAST_HOST = '@defer (when alerts.toastActive(); prefetch on idle) { <sa-toast /> }';

/**
 * Puts the toasts of `AlertService` in the root component, so every screen (the login too) can show them. A component
 * with an external template keeps it: the caller adds `TOAST_HOST` to that file.
 */
export function addToastHost(source: string, className: string): string {
  if (source.includes('SaToast')) return source;
  const file = parseSource(source);
  const template = componentMetadata(file, className)
    .getProperty('template')
    ?.asKind(SyntaxKind.PropertyAssignment)
    ?.getInitializer();
  if (template && Node.isStringLiteral(template)) {
    template.setLiteralValue(`${template.getLiteralValue().trimEnd()}${TOAST_HOST}`);
  } else if (template && Node.isNoSubstitutionTemplateLiteral(template)) {
    template.setLiteralValue(`${template.getLiteralText().trimEnd()}\n${TOAST_HOST}\n`);
  }
  file.getClassOrThrow(className).insertProperty(0, {
    name: 'alerts',
    scope: Scope.Protected,
    isReadonly: true,
    initializer: 'inject(AlertService)',
  });
  addNamedImports(file, { module: '@angular/core', names: ['inject'] });
  addNamedImports(file, { module: '@shared/services/alert.service', names: ['AlertService'] });
  return addComponentImport(
    file.getFullText(),
    className,
    'SaToast',
    '@shared/components/sa-toast/sa-toast',
  );
}

/**
 * Gives the component an inline `template` instead of template and style files, and makes it
 * `OnPush`. The files themselves are for the caller to delete.
 */
export function inlineComponentTemplate(
  source: string,
  className: string,
  template: string,
): string {
  const file = parseSource(source);
  const metadata = componentMetadata(file, className);

  for (const name of ['templateUrl', 'styleUrl', 'styleUrls', 'styles']) {
    metadata.getProperty(name)?.remove();
  }
  const current = metadata.getProperty('template')?.asKind(SyntaxKind.PropertyAssignment);
  if (current) current.setInitializer(quote(template));
  else metadata.addPropertyAssignment({ name: 'template', initializer: quote(template) });

  if (!metadata.getProperty('changeDetection')) {
    metadata.addPropertyAssignment({
      name: 'changeDetection',
      initializer: 'ChangeDetectionStrategy.OnPush',
    });
    addNamedImports(file, { module: '@angular/core', names: ['ChangeDetectionStrategy'] });
  }
  return file.getFullText();
}

/**
 * Appends an expression to the `providers` array of the application config, with the imports it
 * needs. An expression that is already there is not added twice.
 */
export function addProvider(
  source: string,
  expression: string,
  imports: readonly ImportSpec[],
): string {
  const file = parseSource(source);
  const array = file
    .getDescendantsOfKind(SyntaxKind.PropertyAssignment)
    .find((property) => property.getName() === 'providers')
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  if (!array) throw new Error('Could not find the "providers" array to add the provider to.');

  if (!array.getElements().some((element) => element.getText() === expression)) {
    array.addElement(expression, { useNewLines: true });
  }
  for (const spec of imports) addNamedImports(file, spec);
  return file.getFullText();
}

export interface NavigationItemSpec {
  id: string;
  title: string;
  link: string;
  icon?: string;
  group?: string;
  beforeId?: string;
}

/** Appends a page to the first group of the `APP_NAVIGATION` tree, unless its id is there. */
export function addNavigationItem(source: string, spec: NavigationItemSpec): string {
  const file = parseSource(source);
  const tree = file
    .getVariableDeclaration('APP_NAVIGATION')
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  const group = tree
    ?.getElements()
    .filter(Node.isObjectLiteralExpression)
    .find(
      (candidate) => spec.group === undefined || stringProperty(candidate, 'label') === spec.group,
    );
  const items = group
    ?.getProperty('items')
    ?.asKind(SyntaxKind.PropertyAssignment)
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  if (!items) {
    throw new Error('Could not find the "APP_NAVIGATION" tree with a group that has "items".');
  }

  const declared = items
    .getElements()
    .filter(Node.isObjectLiteralExpression)
    .some((element) => stringProperty(element, 'id') === spec.id);
  if (!declared) {
    const icon = spec.icon === undefined ? '' : ` icon: ${quote(spec.icon)},`;
    const entry = `{ id: ${quote(spec.id)}, title: ${quote(spec.title)},${icon} type: 'basic', link: ${quote(spec.link)} }`;
    const before = items
      .getElements()
      .findIndex(
        (element) =>
          Node.isObjectLiteralExpression(element) &&
          stringProperty(element, 'id') === spec.beforeId,
      );
    if (before < 0) items.addElement(entry, { useNewLines: true });
    else items.insertElement(before, entry, { useNewLines: true });
  }
  return file.getFullText();
}

/** The exported `routes` array of `app.routes.ts`. */
export function routesArray(file: SourceFile): ArrayLiteralExpression {
  const array = file
    .getVariableDeclaration('routes')
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  if (!array) throw new Error('Could not find the "routes" array to add routes to.');
  return array;
}

/**
 * The `children` of the layout route: the route that lazy-loads a component of the application
 * shell (`@features/app-shell/layout/...`). The routes of the application live inside it.
 */
export function layoutChildren(routes: ArrayLiteralExpression): ArrayLiteralExpression | undefined {
  return routes
    .getElements()
    .filter(Node.isObjectLiteralExpression)
    .filter((route) =>
      (route.getProperty('loadComponent')?.getText() ?? '').includes('@features/app-shell/layout/'),
    )
    .map((route) =>
      route
        .getProperty('children')
        ?.asKind(SyntaxKind.PropertyAssignment)
        ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression),
    )
    .find((children) => children !== undefined);
}

/**
 * Appends routes to the exported `routes` array, skipping those that are already declared. With
 * the application shell they go to the children of its layout route, so the shell wraps them.
 */
export function addRoutes(source: string, routes: readonly RouteSpec[]): string {
  const file = parseSource(source);
  const top = routesArray(file);
  const array = layoutChildren(top) ?? top;

  for (const route of routes) {
    const declared = array
      .getElements()
      .filter(Node.isObjectLiteralExpression)
      .some((element) => isSameRoute(element, route));
    if (declared) continue;
    // Before a catch-all, which would take every address declared after it.
    const catchAll = array
      .getElements()
      .findIndex((element) => /\bpath:\s*['"`]\*\*['"`]/.test(element.getText()));
    const entry = Writers.object(routeProperties(route));
    if (catchAll < 0) array.addElement(entry, { useNewLines: true });
    else array.insertElement(catchAll, entry, { useNewLines: true });
  }
  return file.getFullText();
}

/** Puts the login first and outside the layout, unless the project has a `login` of its own. */
export function addLoginRoute(source: string, title: string): string {
  const file = parseSource(source);
  if (/\bpath:\s*['"`]login['"`]/.test(file.getText())) return source;
  routesArray(file).insertElement(
    0,
    `{ path: 'login', title: ${quote(title)}, loadComponent: () => import('@features/login/login').then((m) => m.Login) }`,
    { useNewLines: true },
  );
  return file.getFullText();
}

/** True when `routes` has something the starter did not write: more than its home and the redirects to it. */
export function hasOwnRoutes(source: string): boolean {
  return routesArray(parseSource(source))
    .getElements()
    .some((element) => {
      const text = element.getText();
      const redirect = /\bredirectTo:/.test(text) && /\bpath:\s*['"`](\*\*)?['"`]/.test(text);
      return !redirect && !text.includes('@features/home/home.routes');
    });
}

/** Removes a property from a class, along with the imports that only that property used. */
export function removeClassProperty(
  source: string,
  className: string,
  propertyName: string,
): string {
  const file = parseSource(source);
  const declaration = file.getClass(className);
  if (!declaration) throw new Error(`Could not find the class "${className}".`);

  const property = declaration.getProperty(propertyName);
  if (!property) return source;

  const used = new Set(
    property.getDescendantsOfKind(SyntaxKind.Identifier).map((identifier) => identifier.getText()),
  );
  property.remove();

  for (const name of used) {
    const stillUsed = file
      .getDescendantsOfKind(SyntaxKind.Identifier)
      .some(
        (identifier) =>
          identifier.getText() === name && !Node.isImportSpecifier(identifier.getParent()),
      );
    if (stillUsed) continue;
    for (const importDeclaration of file.getImportDeclarations()) {
      const unused = importDeclaration.getNamedImports().find((named) => named.getName() === name);
      if (!unused) continue;
      unused.remove();
      const empty =
        importDeclaration.getNamedImports().length === 0 &&
        importDeclaration.getDefaultImport() === undefined &&
        importDeclaration.getNamespaceImport() === undefined;
      if (empty) importDeclaration.remove();
    }
  }

  // Nothing is left in the body: write `class A {}` instead of an empty line between the braces.
  if (declaration.getMembers().length === 0) {
    const open = declaration.getFirstChildByKindOrThrow(SyntaxKind.OpenBraceToken);
    const close = declaration.getLastChildByKindOrThrow(SyntaxKind.CloseBraceToken);
    file.replaceText([open.getEnd(), close.getStart()], '');
  }
  return file.getFullText();
}

export function addNamedImports(file: SourceFile, { module, names }: ImportSpec): void {
  const declaration =
    file.getImportDeclaration((candidate) => candidate.getModuleSpecifierValue() === module) ??
    file.addImportDeclaration({ moduleSpecifier: module });
  for (const name of names) {
    if (!declaration.getNamedImports().some((named) => named.getName() === name)) {
      declaration.addNamedImport(name);
    }
  }
}

export function stringProperty(route: ObjectLiteralExpression, name: string): string | undefined {
  const initializer = route
    .getProperty(name)
    ?.asKind(SyntaxKind.PropertyAssignment)
    ?.getInitializer();
  return initializer && Node.isStringLiteral(initializer)
    ? initializer.getLiteralValue()
    : undefined;
}

function isSameRoute(existing: ObjectLiteralExpression, route: RouteSpec): boolean {
  if (stringProperty(existing, 'path') !== route.path) return false;
  return route.lazy
    ? existing.getProperty('loadChildren') !== undefined
    : stringProperty(existing, 'redirectTo') === route.redirectTo;
}

function routeProperties(route: RouteSpec): Record<string, string> {
  const properties: Record<string, string> = { path: quote(route.path) };
  if (route.pathMatch) properties['pathMatch'] = quote(route.pathMatch);
  if (route.redirectTo !== undefined) properties['redirectTo'] = quote(route.redirectTo);
  if (route.lazy) {
    properties['loadChildren'] =
      `() => import(${quote(route.lazy.file)}).then((m) => m.${route.lazy.exportName})`;
  }
  return properties;
}

/** `value` as a single-quoted TypeScript string literal. */
export function quote(value: string): string {
  return `'${value.replaceAll('\\', '\\\\').replaceAll("'", "\\'")}'`;
}
