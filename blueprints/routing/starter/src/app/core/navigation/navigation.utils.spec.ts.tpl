import { buildBreadcrumbs, findNavigationMatch } from './navigation.utils';
import type { NavigationGroup } from './navigation.types';

const TREE: NavigationGroup[] = [
  {
    label: 'General',
    items: [
      { id: 'home', title: 'Home', link: '/home', icon: 'Home' },
      { id: 'secret', title: 'Secret', link: '/secret', hidden: () => true },
    ],
  },
  {
    label: 'Admin',
    items: [
      {
        id: 'users',
        title: 'Users',
        link: '/admin/users',
        children: [{ id: 'roles', title: 'Roles', link: '/admin/users/roles' }],
      },
    ],
  },
];

describe('findNavigationMatch', () => {
  it('encuentra la cadena de elementos y el grupo de una URL', () => {
    const match = findNavigationMatch(TREE, '/admin/users/roles?tab=1');
    expect(match?.path.map((item) => item.id)).toEqual(['users', 'roles']);
    expect(match?.groupLabel).toBe('Admin');
  });

  it('encaja las rutas que cuelgan de un elemento y nada más', () => {
    expect(findNavigationMatch(TREE, '/admin/users/42')?.path.at(-1)?.id).toBe('users');
    expect(findNavigationMatch(TREE, '/homes')).toBeNull();
  });
});

describe('buildBreadcrumbs', () => {
  it('lista el grupo y los elementos, y solo la última miga no tiene enlace', () => {
    expect(buildBreadcrumbs(TREE, '/admin/users/roles')).toEqual([
      { label: 'Admin', isLast: false },
      { label: 'Users', link: '/admin/users', isLast: false },
      { label: 'Roles', isLast: true },
    ]);
  });

  it('usa los segmentos de la ruta cuando el árbol no tiene un elemento para la URL', () => {
    expect(buildBreadcrumbs(TREE, '/my-reports').map((crumb) => crumb.label)).toEqual([
      'My Reports',
    ]);
  });
});
