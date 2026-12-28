import type { BreadcrumbItem } from './breadcrumb.types';
import type { NavigationGroup, NavigationItem } from './navigation.types';

/** La cadena de elementos (la raíz primero) que encaja con una URL, y la etiqueta del grupo al que pertenece. */
export interface NavigationMatch {
  readonly groupLabel: string;
  readonly path: readonly NavigationItem[];
}

function normalizeUrl(url: string): string {
  return url.split('?')[0]?.split('#')[0] ?? '';
}

/** `my-profile` becomes `My Profile`. */
function humanizeSegment(segment: string): string {
  return segment
    .split('-')
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(' ');
}

/**
 * Encuentra el elemento de una URL. Un elemento encaja cuando la URL es igual a su enlace o lo continúa tras una
 * `/`; gana el enlace más largo, después el elemento más profundo y después el primero del árbol.
 */
export function findNavigationMatch(
  tree: readonly NavigationGroup[],
  url: string,
): NavigationMatch | null {
  const target = normalizeUrl(url);
  let best: NavigationMatch | null = null;

  const visit = (
    items: readonly NavigationItem[],
    parents: readonly NavigationItem[],
    groupLabel: string,
  ): void => {
    for (const item of items) {
      const path = [...parents, item];
      const matches = item.link && (target === item.link || target.startsWith(`${item.link}/`));
      if (matches && (!best || isBetter(path, best.path))) best = { groupLabel, path };
      if (item.children) visit(item.children, path, groupLabel);
    }
  };
  for (const group of tree) visit(group.items, [], group.label);
  return best;
}

function isBetter(
  candidate: readonly NavigationItem[],
  current: readonly NavigationItem[],
): boolean {
  const candidateLink = candidate.at(-1)?.link?.length ?? 0;
  const currentLink = current.at(-1)?.link?.length ?? 0;
  if (candidateLink !== currentLink) return candidateLink > currentLink;
  return candidate.length > current.length;
}

/**
 * Las migas de una URL: el grupo y la cadena de elementos. Una URL que no encaja con ningún elemento recurre a
 * sus segmentos de ruta.
 */
export function buildBreadcrumbs(
  tree: readonly NavigationGroup[],
  url: string,
): BreadcrumbItem[] {
  const match = findNavigationMatch(tree, url);
  const crumbs: Omit<BreadcrumbItem, 'isLast'>[] = [];

  if (match) {
    const group = match.groupLabel.trim();
    const [first] = match.path;
    const repeatsFirst = group.toLowerCase() === first?.title.trim().toLowerCase();
    if (group && first && !isHidden(first) && !repeatsFirst) crumbs.push({ label: group });

    match.path.forEach((item, index) => {
      const isLastItem = index === match.path.length - 1;
      crumbs.push({
        label: item.title,
        link: item.type === 'collapsable' ? undefined : item.link,
        icon: isLastItem ? item.icon : undefined,
      });
    });
  } else {
    for (const segment of normalizeUrl(url).split('/').filter(Boolean)) {
      crumbs.push({ label: humanizeSegment(segment) });
    }
  }

  return crumbs.map((crumb, index) => {
    const isLast = index === crumbs.length - 1;
    return { ...crumb, link: isLast ? undefined : crumb.link, isLast };
  });
}

function isHidden(item: NavigationItem): boolean {
  return item.hidden?.(item) ?? false;
}
