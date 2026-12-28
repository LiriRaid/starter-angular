import type { NavigationGroup } from '@core/navigation/navigation.types';

/**
 * El árbol de navegación de la aplicación. Lo leen los títulos de página y las migas, y también la
 * barra lateral cuando se añade la estructura. Los enlaces son cadenas simples: las rutas se quedan en cada
 * feature's `<feature>.routes.ts`.
 */
export const APP_NAVIGATION: readonly NavigationGroup[] = [
  {
    label: 'General',
    items: [{ id: 'home', title: 'Home', icon: 'Home', type: 'basic', link: '/home' }],
  },
  // Los elementos se anidan a cualquier profundidad, se pueden ocultar de la barra lateral y pueden exigir un permiso:
  // {
  //   label: 'Administración',
  //   items: [
  //     {
  //       id: 'users',
  //       title: 'Usuarios',
  //       type: 'collapsable',
  //       children: [
  //         { id: 'users-list', title: 'Todos los usuarios', link: '/admin/users', permission: 'users.view' },
  //       ],
  //     },
  //   ],
  // },
];
