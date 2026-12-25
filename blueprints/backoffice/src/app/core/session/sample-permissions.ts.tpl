/**
 * El catálogo de permisos de ejemplo: lo usan la sesión de ejemplo (que los tiene todos) y la pantalla de Permisos.
 * Cuando conectes tu backend, el catálogo real sale de tu API (`UsersService.permissions()`); estos códigos son los que
 * la interfaz ya consulta con `SessionService.hasPermission`, así que conviene conservarlos.
 */
export const SAMPLE_PERMISSIONS: readonly { readonly code: string; readonly name: string }[] = [
  { code: 'backoffice.access', name: 'Entrar al backoffice' },
  { code: 'design.write', name: 'Guardar las preferencias de diseño' },
  { code: 'storefront.read', name: 'Ver el diseño de la tienda' },
  { code: 'storefront.write', name: 'Publicar el diseño de la tienda y editar productos' },
  { code: 'users.read', name: 'Ver usuarios administrativos' },
  { code: 'users.manage', name: 'Asignar roles y activar accesos administrativos' },
  { code: 'roles.read', name: 'Ver roles' },
  { code: 'roles.manage', name: 'Crear y administrar roles' },
  { code: 'permissions.read', name: 'Consultar el catálogo de permisos' },
  { code: 'orders.read', name: 'Ver pedidos' },
  { code: 'orders.manage', name: 'Aprobar, rechazar y cancelar pedidos' },
  { code: 'messages.read', name: 'Ver conversaciones y el buzón' },
  { code: 'messages.manage', name: 'Responder conversaciones y correos' },
];

export const SAMPLE_PERMISSION_CODES: readonly string[] = SAMPLE_PERMISSIONS.map(({ code }) => code);
