import { NavigationItem } from '@core/navigation/navigation.types';
import {
  flattenNavigation,
  getFolderRootLink,
  hasActiveDescendant,
  isNavigationItemActive,
  normalizeSidebarUrl,
  searchNavigation,
} from './sidebar-navigation.utils';

describe('sidebar-navigation.utils', () => {
  const navigationTree = [
    {
      label: 'Sistema',
      items: [
        {
          id: '1',
          title: 'Configuración',
          children: [
            {
              id: '11',
              title: 'Resumen',
              link: '/reports/summary',
            },
            {
              id: '12',
              title: 'Notificaciones',
              link: '/reports/alerts',
            },
          ],
        },
      ],
    },
  ];

  it('normaliza las URL quitando parámetros y fragmentos', () => {
    expect(normalizeSidebarUrl('/dashboard?tab=open#stats')).toBe('/dashboard');
  });

  it('detecta los elementos activos y sus descendientes a partir de la URL actual', () => {
    const folder = navigationTree[0].items[0];

    expect(isNavigationItemActive(folder, '/reports/alerts')).toBe(true);
    expect(hasActiveDescendant(folder.children, '/reports/alerts')).toBe(true);
  });

  it('construye el enlace raíz común de una carpeta a partir de los enlaces de sus hojas', () => {
    const folder = navigationTree[0].items[0] as NavigationItem;

    expect(getFolderRootLink(folder)).toBe('/reports');
  });

  describe('flattenNavigation', () => {
    const tree = [
      {
        label: 'General',
        items: [
          { id: 'metrics', title: 'Métricas', link: '/metrics' },
          { id: 'secret', title: 'Secreto', link: '/secret', hidden: () => true },
        ],
      },
      {
        label: 'Sistema',
        items: [
          {
            id: 'reports',
            title: 'Configuración',
            children: [
              { id: 'summary', title: 'Resumen', link: '/reports/summary' },
              {
                id: 'notifications',
                title: 'Notificaciones',
                link: '/reports/alerts',
                children: [{ id: 'email', title: 'Correo', link: '/reports/alerts/email' }],
              },
            ],
          },
        ],
      },
    ] as const;

    it('lista cada elemento con enlace, con los títulos de las carpetas que lo contienen', () => {
      const entries = flattenNavigation(tree, () => false);
      expect(entries.map((entry) => entry.link)).toEqual([
        '/metrics',
        '/secret',
        '/reports/summary',
        '/reports/alerts',
        '/reports/alerts/email',
      ]);
      expect(
        entries.find((entry) => entry.link === '/reports/alerts/email')?.trail,
      ).toEqual(['Configuración', 'Notificaciones']);
      expect(entries.find((entry) => entry.link === '/metrics')?.trail).toEqual([]);
    });

    it('deja fuera los elementos ocultos y lo que contienen', () => {
      const entries = flattenNavigation(tree, (item) => !!item.hidden?.(item));
      expect(entries.map((entry) => entry.link)).not.toContain('/secret');
    });

    it('toma el icono del elemento, o el de su carpeta', () => {
      const withIcons = [
        {
          label: 'A',
          items: [
            {
              id: 'f',
              title: 'Folder',
              icon: 'Settings',
              children: [{ id: 'c', title: 'Child', link: '/c' }],
            },
          ],
        },
      ];
      expect(flattenNavigation(withIcons, () => false)[0].icon).toBe('Settings');
    });
  });

  describe('searchNavigation', () => {
    const entries = [
      { id: 'metrics', title: 'Métricas', link: '/metrics', trail: [] as string[] },
      { id: 'summary', title: 'Resumen', link: '/reports/summary', trail: ['Configuración'] },
      {
        id: 'email',
        title: 'Correo',
        link: '/reports/email',
        trail: ['Configuración', 'Notificaciones'],
      },
    ];

    it('compara el título sin distinguir mayúsculas ni acentos', () => {
      expect(searchNavigation(entries, 'METRICAS').map((entry) => entry.id)).toEqual(['metrics']);
      expect(searchNavigation(entries, 'configuracion').map((entry) => entry.id)).toEqual([
        'summary',
        'email',
      ]);
    });

    it('compara también las carpetas que contienen el elemento', () => {
      expect(searchNavigation(entries, 'notific').map((entry) => entry.id)).toEqual(['email']);
    });

    it('no encuentra nada con una búsqueda vacía', () => {
      expect(searchNavigation(entries, '   ')).toEqual([]);
    });
  });
});
