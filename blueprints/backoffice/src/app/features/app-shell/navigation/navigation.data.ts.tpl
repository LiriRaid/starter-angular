import type { NavigationGroup } from '@core/navigation/navigation.types';

/**
 * El árbol de navegación del panel: lo leen el sidebar, los títulos de página, el breadcrumb, la búsqueda y el Inicio.
 * Los enlaces son texto: las rutas viven en `app.routes.ts` y en el `<feature>.routes.ts` de cada módulo. Para un
 * módulo nuevo, agrega su item aquí y su ruta allá.
 */
export const APP_NAVIGATION: readonly NavigationGroup[] = [
  {
    label: 'General',
    items: [
      { id: 'home', title: 'Inicio', icon: 'Home', type: 'basic', link: '/home', description: 'La bienvenida al proyecto y lo que falta conectar.' },
      { id: 'metrics', title: 'Métricas', icon: 'LayoutGrid', type: 'basic', link: '/metrics', description: 'Ventas, pedidos e inventario por periodo, con PDF y Excel.' },
      { id: 'notifications', title: 'Notificaciones', icon: 'Bell', type: 'basic', link: '/notifications', description: 'Lo que espera tu atención: pagos por revisar y lo más gustado.' },
    ],
  },
  {
    label: 'Administración',
    items: [
      { id: 'users', title: 'Usuarios', icon: 'Users', type: 'basic', link: '/users', description: 'Quién entra al panel, con qué roles y si está activo.' },
      { id: 'roles', title: 'Roles', icon: 'ShieldCheck', type: 'basic', link: '/roles', description: 'Grupos de permisos con su color e icono.' },
      { id: 'permissions', title: 'Permisos', icon: 'Lock', type: 'basic', link: '/permissions', description: 'El catálogo de lo que cada rol puede hacer.' },
      { id: 'orders', title: 'Órdenes', icon: 'Receipt', type: 'basic', link: '/orders', description: 'Revisar pagos, aprobar, rechazar, cancelar y el envío.' },
      { id: 'customers', title: 'Clientes', icon: 'BookUser', type: 'basic', link: '/customers', description: 'Quién compra, sus datos y el boletín.' },
    ],
  },
  {
    label: 'Mensajería',
    items: [
      { id: 'conversations', title: 'Conversaciones', icon: 'MessagesSquare', type: 'basic', link: '/conversations', description: 'El chat con tus clientes, con notas y respuestas guardadas.' },
      { id: 'mail', title: 'Buzón', icon: 'Mail', type: 'basic', link: '/mail', description: 'Los correos de tus clientes y las respuestas del equipo.' },
    ],
  },
  {
    label: 'Sistema',
    items: [
      { id: 'products', title: 'Productos', icon: 'Tag', type: 'basic', link: '/products', description: 'El catálogo: fotos, precios, variantes y la venta en tienda.' },
      {
        id: 'preference-design',
        title: 'Preferencias de Diseño',
        icon: 'SlidersHorizontal',
        type: 'basic',
        link: '/preference-design',
        // Solo la abre el botón del menú de usuario; conserva su título y su breadcrumb.
        hidden: () => true,
      },
      { id: 'docs', title: 'Guía del proyecto', icon: 'FileText', type: 'basic', link: '/docs', hidden: () => true },
    ],
  },
];
