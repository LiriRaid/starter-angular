/** El sitio de Starter Angular; mientras no exista, su repositorio es su casa. */
export const STARTER_ANGULAR_URL = 'https://github.com/LiriRaid/starter-angular';

/** Un paso para terminar el proyecto: qué conectar y en qué archivo. */
export interface BuildStep {
  readonly icon: string;
  readonly title: string;
  readonly text: string;
  readonly file: string;
}

/** Lo que falta para que el panel trabaje con tus datos: todo lo demás ya viene construido. */
export const BUILD_STEPS: readonly BuildStep[] = [
  { icon: 'KeyRound', title: 'Autenticación', text: 'Conecta tu inicio de sesión (Google, correo, Supabase, Auth0…) en el puerto de sesión.', file: 'src/app/core/session' },
  { icon: 'Database', title: 'Datos', text: 'Cada módulo tiene su adaptador HTTP comentado: cambia los datos de ejemplo por tu API.', file: 'src/app/data.providers.ts' },
  { icon: 'Building2', title: 'Tu negocio', text: 'Nombre, logo, sitio y zona horaria que el panel usa en correos y reportes.', file: 'src/app/core/common/business.ts' },
  { icon: 'Coins', title: 'Moneda y país', text: 'El símbolo de los precios y el país de los teléfonos guardados sin código.', file: 'src/app/shared/utils' },
  { icon: 'Radio', title: 'Tiempo real', text: 'Los métodos `watch` de cada servicio esperan tu canal (WebSocket, SSE, Realtime…).', file: 'src/app/shared/inbox' },
];

/** Los enlaces de Starter Angular. */
export const STARTER_LINKS: readonly { readonly label: string; readonly icon: string; readonly href: string }[] = [
  { label: 'Documentación', icon: 'BookOpen', href: `${STARTER_ANGULAR_URL}/tree/main/docs` },
  { label: 'Decisiones de arquitectura', icon: 'Compass', href: `${STARTER_ANGULAR_URL}/tree/main/docs/adr` },
  { label: 'Código en GitHub', icon: 'GitHub', href: STARTER_ANGULAR_URL },
];
