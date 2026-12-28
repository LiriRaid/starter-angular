import { NavigationGroup, NavigationItem } from '@core/navigation/navigation.types';

export function normalizeSidebarUrl(url: string): string {
  return url.split('?')[0].split('#')[0];
}

export function isNavigationItemActive(item: NavigationItem, currentUrl: string): boolean {
  if (item.link && (currentUrl === item.link || currentUrl.startsWith(item.link + '/'))) {
    return true;
  }

  return !!item.children?.some((child) => isNavigationItemActive(child, currentUrl));
}

export function hasActiveDescendant(
  items: readonly NavigationItem[] | undefined,
  currentUrl: string,
): boolean {
  return !!items?.some((item) => isNavigationItemActive(item, currentUrl));
}

export function getFolderRootLink(folder: NavigationItem): string | null {
  const leafLinks = collectLeafLinks(folder);
  if (!leafLinks.length) return null;

  const split = leafLinks.map((link) => link.split('/').filter(Boolean));
  const minLen = Math.min(...split.map((segments) => segments.length));

  const prefix: string[] = [];
  for (let index = 0; index < minLen; index++) {
    const segment = split[0][index];
    if (split.every((segments) => segments[index] === segment)) {
      prefix.push(segment);
    } else {
      break;
    }
  }

  return prefix.length ? `/${prefix.join('/')}` : null;
}

function collectLeafLinks(item: NavigationItem): string[] {
  const stack: NavigationItem[] = [...(item.children ?? [])];
  const links: string[] = [];

  while (stack.length) {
    const current = stack.shift()!;
    if (current.link) {
      links.push(current.link);
    } else if (current.children?.length) {
      stack.unshift(...current.children);
    }
  }

  return links;
}

/** Un elemento de la navegación que lleva a algún sitio, con los títulos de las carpetas que lo contienen. */
export interface NavigationEntry {
  readonly id: string;
  readonly title: string;
  readonly link: string;
  readonly icon?: string;
  /** Los títulos de las carpetas en las que está, de la más externa a la más interna. */
  readonly trail: readonly string[];
}

/** Cada elemento con enlace, en el orden del árbol; se omiten los ocultos y lo que contienen. */
export function flattenNavigation(
  groups: readonly NavigationGroup[],
  isHidden: (item: NavigationItem) => boolean,
): readonly NavigationEntry[] {
  const entries: NavigationEntry[] = [];

  const visit = (
    item: NavigationItem,
    trail: readonly string[],
    inheritedIcon: string | undefined,
  ): void => {
    if (isHidden(item)) return;
    const icon = item.icon ?? inheritedIcon;
    if (item.link) entries.push({ id: item.id, title: item.title, link: item.link, icon, trail });
    for (const child of item.children ?? []) visit(child, [...trail, item.title], icon);
  };

  for (const group of groups) for (const item of group.items) visit(item, [], undefined);
  return entries;
}

const plain = (text: string): string =>
  text
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase();

/** Las entradas cuyo título, o el de una carpeta que las contiene, incluye `query` (mayúsculas y acentos no importan). */
export function searchNavigation(
  entries: readonly NavigationEntry[],
  query: string,
): readonly NavigationEntry[] {
  const needle = plain(query.trim());
  if (!needle) return [];
  return entries.filter((entry) =>
    [entry.title, ...entry.trail].some((title) => plain(title).includes(needle)),
  );
}
