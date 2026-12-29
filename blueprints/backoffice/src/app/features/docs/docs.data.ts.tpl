/** Un trozo de una página de documentación. */
export type DocBlock =
  | { readonly kind: 'text'; readonly text: string }
  | { readonly kind: 'heading'; readonly text: string }
  | { readonly kind: 'list'; readonly items: readonly string[] }
  | { readonly kind: 'code'; readonly language: string; readonly code: string }
  | { readonly kind: 'note'; readonly text: string }
  | { readonly kind: 'steps'; readonly steps: readonly DocStep[] };

export interface DocStep {
  readonly title: string;
  readonly text: string;
  readonly code?: string;
}

export interface DocPage {
  readonly id: string;
  readonly title: string;
  /** Nombre de un icono registrado en core/common/icons. */
  readonly icon: string;
  readonly summary: string;
  readonly blocks: readonly DocBlock[];
}

export interface DocSection {
  readonly label: string;
  readonly pages: readonly DocPage[];
}

/** El boletín del proyecto: con qué está hecho, cómo está ordenado y qué reglas sigue. */
const BULLETIN: DocPage = {
  id: 'bulletin',
  title: 'Boletín del proyecto',
  icon: 'FileText',
  summary: 'La arquitectura, las tecnologías y las convenciones de __PROJECT_NAME__.',
  blocks: [
    { kind: 'heading', text: 'Arquitectura' },
    { kind: 'text', text: 'Screaming Architecture: las carpetas dicen qué hace el producto, no qué piezas de Angular usa.' },
    {
      kind: 'list',
      items: [
        'src/app/core: la infraestructura que toda la aplicación necesita una vez (sesión, cliente HTTP, tema, navegación, preferencias de diseño, presencia).',
        'src/app/features: una carpeta por capacidad del negocio, con sus rutas y sus servicios (pedidos, clientes, productos, conversaciones, buzón, métricas, usuarios).',
        'src/app/shared: lo que usan dos o más features: los componentes sa-, y el dominio común en shared/orders, shared/products y shared/inbox.',
      ],
    },
    { kind: 'note', text: 'Una feature importa de core y de shared, nunca de otra feature. Lo que dos features necesitan sube a shared/<dominio>.' },
    { kind: 'heading', text: 'Los datos' },
    { kind: 'text', text: 'Cada dominio está detrás de una puerta: una clase abstracta que la pantalla pide por inyección. Por defecto responde con datos de ejemplo que reaccionan a cada acción; al lado está el adaptador HTTP con los endpoints que espera.' },
    { kind: 'code', language: 'ts', code: "// app.config.ts: cambia los datos de ejemplo por tu API.\nprovideSampleData(), // en desarrollo\nprovideHttpData(),   // contra tu backend" },
    { kind: 'text', text: 'Para conectar tu backend completa los http-*.service.ts y escribe tu lógica en las features. La autenticación es el puerto SessionSource, en core/session.' },
    { kind: 'text', text: 'Para que cada carga mida lo que va a llegar, tu sesión puede mandar skeletonHints (la referencia es sample-skeleton-hints.ts) y cada fila de Conversaciones y Buzón la forma de su hilo en shape (chatShapes y mailShapes la calculan de los datos de ejemplo).' },
    { kind: 'heading', text: 'Tecnologías' },
    {
      kind: 'list',
      items: [
        'Angular con componentes standalone, señales y detección de cambios OnPush.',
        'TypeScript en modo estricto.',
        'Tailwind CSS, con los tokens del tema en src/styles/theme/theme-styles.css.',
        'Componentes propios sa- en src/app/shared/components; iconos de Lucide.',
        'RxJS donde hay flujos; señales para el estado.',
        'Vitest para las pruebas; ESLint y Prettier si se eligieron al crear el proyecto.',
        'GSAP (animación del inicio de sesión), Tiptap (editor de Conversaciones y Buzón), jsPDF, pdf.js y write-excel-file (reportes de Métricas).',
      ],
    },
    { kind: 'note', text: 'La versión exacta de cada paquete está en package.json.' },
    { kind: 'heading', text: 'Convenciones' },
    {
      kind: 'list',
      items: [
        'Los textos de la interfaz van en español.',
        'Para un botón de acción, <sa-button>; para uno con diseño propio (chips, miniaturas, acordeones, asas), <button sa-button>.',
        'Los componentes reutilizables viven en shared/components y reciben sus datos por inputs, no de un servicio de negocio.',
        'Los colores salen de los tokens del tema, así el modo claro, el oscuro y la paleta funcionan solos.',
        'Las pantallas que cargan datos dibujan su skeleton sobre la vista real (saSkeletonRegion): cada dato marcado es una barra del largo que anuncia tu API.',
        'Cada pieza nueva lleva su prueba (*.spec.ts) al lado.',
      ],
    },
    { kind: 'heading', text: 'Antes de publicar' },
    {
      kind: 'list',
      items: [
        'La sesión de ejemplo acepta cualquier contraseña: cambia provideSampleData() por tus adaptadores y tu autenticación.',
        'Tu negocio (nombre, logo, foto del chat, sitio y zona horaria) está en src/app/core/common/business.ts.',
        'Tu hosting debe enviar Content-Security-Policy: frame-ancestors \'none\' (nadie puede meter el panel en un marco), X-Content-Type-Options: nosniff y Referrer-Policy: strict-origin-when-cross-origin.',
        'La cookie de la sesión va HttpOnly, Secure y SameSite=Lax; lo que cambia datos comprueba el Origin.',
        'El servidor comprueba cada permiso: lo que el panel oculta es comodidad, no seguridad.',
      ],
    },
    { kind: 'heading', text: 'Comandos' },
    { kind: 'code', language: 'bash', code: 'ng serve       # desarrollo, con recarga, en http://localhost:4200\nng test        # pruebas\nng build       # build de producción\nsa generate feature <nombre>   # una feature nueva, en el menú' },
  ],
};

const GETTING_STARTED: DocPage = {
  id: 'getting-started',
  title: 'Primeros pasos',
  icon: 'Play',
  summary: 'Qué generó Starter Angular para __PROJECT_NAME__ y cómo trabajar con ello.',
  blocks: [
    {
      kind: 'text',
      text: 'Esta es una aplicación Angular normal. La generó Starter Angular y no depende de él: nada de aquí habla con el CLI en ejecución, y el Angular CLI oficial sigue funcionando como siempre.',
    },
    { kind: 'heading', text: 'Ejecutarlo' },
    {
      kind: 'code',
      language: 'bash',
      code: 'ng serve   # el servidor de desarrollo, con recarga en vivo, en http://localhost:4200\nng test    # las pruebas unitarias\nng build   # el build de producción',
    },
    { kind: 'heading', text: 'La estructura' },
    {
      kind: 'text',
      text: 'El código sigue la Screaming Architecture: las carpetas dicen qué hace el producto, no qué piezas de Angular usa.',
    },
    {
      kind: 'list',
      items: [
        'src/app/core: lo que toda la aplicación necesita una vez (tema, iconos, preferencias de diseño).',
        'src/app/shared: lo que reutilizan varias features (los componentes sa-, servicios, utilidades).',
        'src/app/features: una carpeta por capacidad del negocio, cada una con sus rutas. Aquí viven la estructura, el inicio y las pantallas.',
      ],
    },
    {
      kind: 'note',
      text: 'Una feature importa de core y de shared, nunca de otra feature. Lo que dos features necesitan pasa a shared.',
    },
    { kind: 'heading', text: 'Seguir adelante' },
    {
      kind: 'list',
      items: [
        'Sigue los tutoriales para añadir una página, usar un componente y cambiar el tema.',
        'Cada pieza tiene un README al lado: src/app/core/theme/README.md, src/app/shared/components/README.md y src/app/features/app-shell/README.md.',
        'Las decisiones detrás de Starter Angular están en su repositorio: github.com/LiriRaid/starter-angular/tree/main/docs.',
      ],
    },
  ],
};

const DESIGN_BASE: DocPage = {
  id: 'design-base',
  title: 'Base de diseño',
  icon: 'Palette',
  summary: 'Valores de diseño, tema claro y oscuro, colores y la página de preferencias de diseño.',
  blocks: [
    {
      kind: 'text',
      text: 'El aspecto de la aplicación sale de variables CSS (tokens) escritas una sola vez en src/styles/theme/theme-styles.css. Los componentes leen esas variables y nunca fijan un color, así los temas claro y oscuro y el color primario cambian todo a la vez.',
    },
    { kind: 'heading', text: 'Usar un token' },
    {
      kind: 'code',
      language: 'html',
      code: '<p class="text-(--app-text-subtle)">Secondary text</p>\n<div class="border border-(--app-border-color) bg-(--app-panel-bg)">A panel</div>',
    },
    { kind: 'heading', text: 'Pruébalo' },
    {
      kind: 'list',
      items: [
        'El interruptor de la cabecera alterna entre claro y oscuro; el selector de color cambia el color primario.',
        'El menú de usuario abre Preferencias de Diseño (/preference-design): la disposición, los colores, el radio, el tamaño de botones, la densidad, el tamaño de fuente y las animaciones se aplican al momento y se conservan con Guardar cambios.',
        'Con la opción UI System, la pestaña UI de esa página lista cada componente instalado con sus variantes y su código.',
      ],
    },
    {
      kind: 'note',
      text: 'El ThemeService de src/app/core/theme guarda el tema y la paleta. Lee src/app/core/theme/README.md antes de añadir un token.',
    },
  ],
};

const COMPONENTS: DocPage = {
  id: 'components',
  title: 'Componentes nativos',
  icon: 'Sparkles',
  summary: 'Los componentes sa-: botones, campos, pestañas, popovers, globos de ayuda y más.',
  blocks: [
    {
      kind: 'text',
      text: 'Los componentes son código Angular normal que vive en tu proyecto (src/app/shared/components), así que puedes leerlos y cambiarlos. Impórtalos desde @shared/components.',
    },
    {
      kind: 'code',
      language: 'ts',
      code: "import { SaButton, SaInput } from '@shared/components';\n\n@Component({\n  imports: [SaButton, SaInput],\n  template: `\n    <sa-input label=\"Name\" [formControl]=\"name\" />\n    <sa-button label=\"Save\" icon=\"Check\" (onClick)=\"save()\" />\n  `,\n})\nexport class Profile {}",
    },
    { kind: 'heading', text: 'Los tres modos de un campo' },
    {
      kind: 'text',
      text: 'sa-input, sa-textarea y sa-select aceptan variant="on" (la etiqueta se apoya en el borde), "in" (dentro, encima del texto) u "over" (encima del campo).',
    },
    { kind: 'heading', text: 'Añadir más' },
    {
      kind: 'code',
      language: 'bash',
      code: 'sa add components',
    },
    {
      kind: 'note',
      text: 'src/app/shared/components/README.md lista los componentes que tiene este proyecto.',
    },
  ],
};

const APP_SHELL: DocPage = {
  id: 'app-shell',
  title: 'Estructura de la aplicación',
  icon: 'LayoutGrid',
  summary: 'La barra lateral, la cabecera y las migas de pan, todas leyendo un mismo árbol de navegación.',
  blocks: [
    {
      kind: 'text',
      text: 'La disposición que enmarca cada página vive en src/app/features/app-shell. La barra lateral, la cabecera y las migas leen un árbol, src/app/features/app-shell/navigation/navigation.data.ts: añade ahí una página y aparece con su título y sus migas.',
    },
    {
      kind: 'code',
      language: 'ts',
      code: "{ id: 'products', title: 'Products', icon: 'Table', type: 'basic', link: '/products' },",
    },
    {
      kind: 'list',
      items: [
        'app.routes.ts carga cada página dentro de la ruta de disposición Main. Una página sin la estructura va fuera de ella y carga Empty.',
        'Un elemento puede estar oculto: conserva su título y sus migas, pero la barra lateral no lo lista (así se llega a la página de preferencias de diseño desde el menú de usuario).',
        'El menú de usuario muestra una identidad de ejemplo: cámbiala por el usuario de tu sesión.',
      ],
    },
    {
      kind: 'note',
      text: 'Las páginas de tablero, usuarios, reportes y ajustes son ejemplos para probar la navegación. Cámbialas por tu producto.',
    },
  ],
};

const TUTORIALS: DocPage = {
  id: 'tutorials',
  title: 'Tutoriales',
  icon: 'Lightbulb',
  summary: 'Tres tareas cortas, paso a paso, con lo que este proyecto ya tiene.',
  blocks: [
    { kind: 'heading', text: 'Añadir una página' },
    {
      kind: 'steps',
      steps: [
        {
          title: 'Genera la feature',
          text: 'Crea la carpeta con sus rutas y añade la página al árbol de navegación.',
          code: 'sa generate feature products',
        },
        {
          title: 'Ábrela',
          text: 'Ejecuta el servidor de desarrollo y pulsa Products en la barra lateral: el título y las migas ya están ahí.',
          code: 'ng serve',
        },
        {
          title: 'Construye la página',
          text: 'Edita src/app/features/products/products.html. Usa los componentes sa- y los valores del tema para que la página lo siga.',
        },
      ],
    },
    { kind: 'heading', text: 'Usar un componente' },
    {
      kind: 'steps',
      steps: [
        {
          title: 'Impórtalo',
          text: 'Añádelo a los imports de tu componente.',
          code: "import { SaButton } from '@shared/components';",
        },
        {
          title: 'Úsalo en la plantilla',
          text: 'Cambia variant, size o icon y mira el resultado.',
          code: '<sa-button label="Create" icon="Plus" variant="outlined" />',
        },
        {
          title: 'Mira todas las variantes',
          text: 'Con la opción UI System, abre Preferencias de Diseño, pestaña UI: cada componente muestra sus variantes y el código de la que elijas.',
        },
      ],
    },
    { kind: 'heading', text: 'Cambiar el tema' },
    {
      kind: 'steps',
      steps: [
        {
          title: 'Pruébalo en vivo',
          text: 'Usa el selector de colores y el interruptor de claro y oscuro del header, o abre Preferencias de Diseño desde el menú de usuario.',
        },
        {
          title: 'Hazlo tuyo',
          text: 'Edita los valores de src/styles/theme/theme-styles.css. Todos los componentes los leen, así que no hay nada más que cambiar.',
        },
      ],
    },
  ],
};

/** Las páginas de la documentación, en el orden del menú lateral. */
export const DOC_SECTIONS: readonly DocSection[] = [
  { label: 'Proyecto', pages: [BULLETIN] },
  { label: 'Documentación', pages: [GETTING_STARTED, DESIGN_BASE, COMPONENTS, APP_SHELL] },
  { label: 'Aprender', pages: [TUTORIALS] },
];

export const DOC_PAGES: readonly DocPage[] = DOC_SECTIONS.flatMap((section) => section.pages);
