import { join } from 'node:path';
import { Node, SyntaxKind } from 'ts-morph';
import { RuntimeError } from '../../errors.js';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { pathExists } from '../fs.js';
import type { FilePlan } from '../plan.js';
import { planEdit, writeEdits } from '../edits/planned.js';
import {
  addComponentImport,
  addNavigationItem,
  addRoutes,
  parseSource,
  quote,
  stringProperty,
} from '../edits/typescript.js';
import {
  addStorePaletteToThemeTab,
  initializeStorePaletteOnPreferencesPage,
} from '../edits/store-design.js';
import { storeSectionsProfile } from '../store-sections/store-sections.js';

const PAGE = 'src/app/features/preference-design';
const STORE_PAGE = 'src/app/features/store-appearance';
const PAGE_FILE = `${PAGE}/preference-design`;
const BLUEPRINT = join(BLUEPRINTS_ROOT, 'store-design');

export const SAMPLE_TRANSLATIONS: Record<string, readonly (readonly [string, string])[]> = {
  'src/app/features/docs/docs.html': [['aria-label="Documentation"', 'aria-label="Documentación"']],
  'src/app/features/docs/docs.spec.ts': [
    ["toContain('Getting started')", "toContain('Primeros pasos')"],
    ["toContain('Native components')", "toContain('Componentes nativos')"],
  ],
  'src/app/features/docs/docs.data.ts': [
    ["title: 'Getting started'", "title: 'Primeros pasos'"],
    ['What Starter Angular generated for ', 'Lo que Starter Angular generó para '],
    [' and how to work with it.', ' y cómo trabajar con ello.'],
    [
      'This is a regular Angular application. Starter Angular generated it and is not a dependency of it: nothing here talks to the CLI at runtime, and the official Angular CLI keeps working as usual.',
      'Esta es una aplicación Angular normal. Starter Angular la generó, pero no es una dependencia: la aplicación no usa el CLI en ejecución y el CLI oficial de Angular sigue funcionando.',
    ],
    ["text: 'Run it'", "text: 'Ejecutar'"],
    ["text: 'The structure'", "text: 'La estructura'"],
    [
      'The code follows the Screaming Architecture: the folders tell what the product does, not which Angular pieces it uses.',
      'El código sigue Screaming Architecture: las carpetas indican qué hace el producto, no qué piezas de Angular utiliza.',
    ],
    [
      'src/app/core: what the whole application needs once (theme, icons, design preferences).',
      'src/app/core: lo que necesita toda la aplicación una sola vez (tema, iconos y preferencias de diseño).',
    ],
    [
      'src/app/shared: what several features reuse (the sa- components, services, utilities).',
      'src/app/shared: lo que reutilizan varias funciones (componentes sa-, servicios y utilidades).',
    ],
    [
      'src/app/features: one folder per business capability, each with its own routes. The app shell, the home and the example pages live here.',
      'src/app/features: una carpeta por función del negocio, cada una con sus rutas. Aquí viven la estructura, el inicio y las páginas de ejemplo.',
    ],
    [
      'A feature imports from core and shared, never from another feature. Anything two features need moves to shared.',
      'Una función importa desde core y shared, nunca desde otra función. Lo que necesitan dos funciones se mueve a shared.',
    ],
    ["text: 'Keep going'", "text: 'Continuar'"],
    [
      'Follow the tutorials to add a page, use a component and change the theme.',
      'Sigue los tutoriales para agregar una página, usar un componente y cambiar el tema.',
    ],
    [
      'Every piece has a README next to it: src/app/core/theme/README.md, src/app/shared/components/README.md and src/app/features/app-shell/README.md.',
      'Cada pieza tiene un README: src/app/core/theme/README.md, src/app/shared/components/README.md y src/app/features/app-shell/README.md.',
    ],
    [
      'The decisions behind Starter Angular are in its repository: github.com/LiriRaid/starter-angular/tree/main/docs.',
      'Las decisiones de Starter Angular están en su repositorio: github.com/LiriRaid/starter-angular/tree/main/docs.',
    ],
    ["title: 'Design base'", "title: 'Base de diseño'"],
    [
      'Tokens, light and dark theme, colours and the design preferences page.',
      'Tokens, temas claro y oscuro, colores y la página de preferencias de diseño.',
    ],
    [
      'The look of the application comes from CSS variables (tokens) written once in src/styles/theme/theme-styles.css. Components read the tokens and never hard-code a colour, so the light and dark themes and the primary colour change everything at once.',
      'La apariencia usa variables CSS (tokens) definidas en src/styles/theme/theme-styles.css. Los componentes leen esos tokens para que el tema y el color primario se apliquen de forma consistente.',
    ],
    ["text: 'Use a token'", "text: 'Usar un token'"],
    ["text: 'Try it'", "text: 'Pruébalo'"],
    [
      'The switch in the header toggles light and dark; the colour picker changes the primary colour.',
      'El interruptor del encabezado cambia entre claro y oscuro; el selector cambia el color primario.',
    ],
    [
      'The user menu opens Preferencias de Diseño (/preference-design): layout, colours, radius, button size, density, font size and animations apply in real time and are kept with Guardar cambios.',
      'El menú de usuario abre Preferencias de Diseño (/preference-design): distribución, colores, radios, tamaños, densidad y animaciones se aplican en tiempo real y se conservan con Guardar cambios.',
    ],
    [
      'With the UI System option, the UI tab of that page lists every installed component with its variants and code.',
      'Con UI System, la pestaña UI muestra los componentes instalados con sus variantes y código.',
    ],
    [
      'The ThemeService in src/app/core/theme keeps the theme and the palette. Read src/app/core/theme/README.md before adding a token.',
      'ThemeService en src/app/core/theme conserva el tema y la paleta. Lee src/app/core/theme/README.md antes de agregar un token.',
    ],
    ["title: 'Native components'", "title: 'Componentes nativos'"],
    [
      'The sa- components: buttons, fields, tabs, popovers, tooltips and more.',
      'Componentes sa-: botones, campos, pestañas, ventanas emergentes, ayudas y más.',
    ],
    [
      'The components are plain Angular code that lives in your project (src/app/shared/components), so you can read and change them. Import them from @shared/components.',
      'Los componentes son código Angular del proyecto (src/app/shared/components), que puedes leer y cambiar. Impórtalos desde @shared/components.',
    ],
    ["text: 'The three modes of a field'", "text: 'Los tres modos de un campo'"],
    [
      'sa-input, sa-textarea and sa-select take variant="on" (the label sits on the border), "in" (inside, above the text) or "over" (above the field).',
      'sa-input, sa-textarea y sa-select aceptan variant="on" (etiqueta en el borde), "in" (dentro, sobre el texto) u "over" (sobre el campo).',
    ],
    ["text: 'Add more'", "text: 'Agregar más'"],
    [
      'src/app/shared/components/README.md lists the components this project has.',
      'src/app/shared/components/README.md enumera los componentes del proyecto.',
    ],
    ["title: 'App shell'", "title: 'Estructura de la aplicación'"],
    [
      'The sidebar, the header and the breadcrumb, all reading one navigation tree.',
      'La barra lateral, el encabezado y la ruta de navegación comparten un árbol.',
    ],
    [
      'The layout that frames every page lives in src/app/features/app-shell. The sidebar, the header and the breadcrumb read one tree, src/app/features/app-shell/navigation/navigation.data.ts: add a page there and it shows up with its title and its breadcrumb.',
      'La estructura de cada página está en src/app/features/app-shell. La barra lateral, el encabezado y la ruta de navegación usan src/app/features/app-shell/navigation/navigation.data.ts: agrega allí una página para mostrarla.',
    ],
    [
      'app.routes.ts loads every page inside the Main layout route. A page without the shell goes outside of it and loads Empty.',
      'app.routes.ts carga las páginas dentro de Main. Una página sin la estructura va fuera y carga Empty.',
    ],
    [
      'An item can be hidden: it keeps its title and breadcrumb but the sidebar does not list it (the design preferences page is reached from the user menu this way).',
      'Una entrada puede estar oculta: conserva su título y ruta de navegación, pero no aparece en la barra lateral.',
    ],
    [
      'The user menu shows an example identity: replace it with the user of your session.',
      'El menú muestra una identidad de ejemplo: reemplázala por el usuario de tu sesión.',
    ],
    [
      'The dashboard, users, reports and settings pages are examples to try the navigation. Replace them with your product.',
      'Las páginas de panel, usuarios, informes y ajustes son ejemplos para probar la navegación. Reemplázalas con tu producto.',
    ],
    ["title: 'Tutorials'", "title: 'Tutoriales'"],
    [
      'Three small tasks, step by step, with what this project already has.',
      'Tres tareas paso a paso con lo que ya incluye este proyecto.',
    ],
    ["text: 'Add a page'", "text: 'Agregar una página'"],
    ["title: 'Generate the feature'", "title: 'Generar la función'"],
    [
      'It creates the folder with its routes and adds the page to the navigation tree.',
      'Crea la carpeta con sus rutas y agrega la página al árbol de navegación.',
    ],
    ["title: 'Open it'", "title: 'Abrirla'"],
    [
      'Run the development server and click Products in the sidebar: the title and the breadcrumb are already there.',
      'Ejecuta el servidor de desarrollo y pulsa Products en la barra lateral: el título y la ruta de navegación ya están listos.',
    ],
    ["title: 'Build the page'", "title: 'Construir la página'"],
    [
      'Edit src/app/features/products/products.html. Use the sa- components and the tokens so the page follows the theme.',
      'Edita src/app/features/products/products.html. Usa los componentes sa- y los tokens para respetar el tema.',
    ],
    ["text: 'Use a component'", "text: 'Usar un componente'"],
    ["title: 'Import it'", "title: 'Importarlo'"],
    ['Add it to the imports of your component.', 'Agrégalo a los imports de tu componente.'],
    ["title: 'Use it in the template'", "title: 'Usarlo en la plantilla'"],
    [
      'Change variant, size or icon and watch the result.',
      'Cambia la variante, el tamaño o el icono y observa el resultado.',
    ],
    ["title: 'See every variant'", "title: 'Ver todas las variantes'"],
    [
      'With the UI System option, open Preferencias de Diseño, tab UI: each component shows its variants and the code of the one you pick.',
      'Con UI System, abre Preferencias de Diseño y la pestaña UI: cada componente muestra sus variantes y el código de la seleccionada.',
    ],
    ["text: 'Change the theme'", "text: 'Cambiar el tema'"],
    ["title: 'Try it live'", "title: 'Probarlo en vivo'"],
    [
      'Use the colour picker and the light and dark switch in the header, or open Preferencias de Diseño from the user menu.',
      'Usa el selector de color y el interruptor claro/oscuro del encabezado, o abre Preferencias de Diseño desde el menú de usuario.',
    ],
    ["title: 'Make it yours'", "title: 'Personalizarlo'"],
    [
      'Edit the tokens in src/styles/theme/theme-styles.css. Every component reads them, so there is nothing else to change.',
      'Edita los tokens en src/styles/theme/theme-styles.css. Todos los componentes los leen, así que no hay que cambiar nada más.',
    ],
    ["label: 'Documentation'", "label: 'Documentación'"],
    ["label: 'Learn'", "label: 'Aprender'"],
  ],
  'src/app/features/home/home.html': [
    [
      'Your application is up and running, built with Starter Angular.',
      'Tu aplicación está funcionando con Starter Angular.',
    ],
    ['>Explore</h2>', '>Explorar</h2>'],
    ['Open <sa-icon', 'Abrir <sa-icon'],
    ['>Read <code>', '>Leer <code>'],
    [
      'The CLI that generated this project: documentation, architecture decisions and source code.',
      'El CLI que generó este proyecto: documentación, decisiones de arquitectura y código fuente.',
    ],
  ],
  'src/app/features/home/home.data.ts': [
    ["title: 'Starter Angular documentation'", "title: 'Documentación de Starter Angular'"],
    [
      'Guides for this project: the structure, the design base, the components and the app shell.',
      'Guías de este proyecto: estructura, base de diseño, componentes y estructura de aplicación.',
    ],
    ["title: 'Learn with tutorials'", "title: 'Aprende con tutoriales'"],
    [
      'Add a page, use a component and change the theme, step by step, in this project.',
      'Agrega una página, usa un componente y cambia el tema paso a paso en este proyecto.',
    ],
    ["title: 'Design base'", "title: 'Base de diseño'"],
    [
      'Tokens, light and dark theme, primary and surface colours and the animations. Try the colour picker and the theme switch in the header.',
      'Tokens, temas claro y oscuro, colores primarios y de superficie, y animaciones. Prueba el selector de color y el cambio de tema en el encabezado.',
    ],
    ["title: 'Native components'", "title: 'Componentes nativos'"],
    [
      'The sa- components of the reference application: buttons, inputs, tabs, popovers, tooltips and more, ready to import from @shared/components.',
      'Componentes sa- de la aplicación de referencia: botones, campos, pestañas, ventanas emergentes y más, listos para importar desde @shared/components.',
    ],
    ["title: 'App shell'", "title: 'Estructura de la aplicación'"],
    [
      'A floating sidebar, the header and the breadcrumb, all reading one navigation tree. Add a page to navigation.data.ts and it shows up.',
      'Barra lateral, encabezado y ruta de navegación que comparten un árbol. Agrega una página a navigation.data.ts para mostrarla.',
    ],
    ["title: 'Example pages'", "title: 'Páginas de ejemplo'"],
    [
      'A dashboard, users, reports and settings to try the sidebar, the nested items and the breadcrumb before you replace them with your product.',
      'Panel, usuarios, informes y ajustes para probar la navegación antes de reemplazarlos con tu producto.',
    ],
    ["label: 'Documentation'", "label: 'Documentación'"],
    ["label: 'Architecture decisions'", "label: 'Decisiones de arquitectura'"],
    ["label: 'Source code'", "label: 'Código fuente'"],
  ],
  'src/app/features/settings/settings.html': [
    ['>Settings</h1>', '>Ajustes</h1>'],
    [
      'Sample sections: use the sidebar to move between them.',
      'Secciones de ejemplo: usa el menú lateral para navegar.',
    ],
  ],
  'src/app/features/settings/settings.spec.ts': [["toContain('Settings')", "toContain('Ajustes')"]],
  'src/app/features/settings/general/settings-general.html': [
    ['>Organization</dt>', '>Organización</dt>'],
    ['>Language</dt>', '>Idioma</dt>'],
    ['>Time zone</dt>', '>Zona horaria</dt>'],
  ],
  'src/app/features/settings/general/settings-general.ts': [
    ["signal('My organization')", "signal('Mi organización')"],
    ["signal('English')", "signal('Español')"],
  ],
  'src/app/features/settings/notifications/settings-notifications.html': [
    ['Notifications</h2>', 'Notificaciones</h2>'],
    ['Email notifications', 'Notificaciones por correo'],
    ['Weekly summary', 'Resumen semanal'],
  ],
  'src/app/features/dashboard/dashboard.html': [
    ['>Dashboard</h1>', '>Panel</h1>'],
    [
      'Sample data: replace this page with the summary of your product.',
      'Datos de ejemplo: reemplaza esta página por el resumen de tu producto.',
    ],
    ['>Latest activity</h2>', '>Actividad reciente</h2>'],
  ],
  'src/app/features/dashboard/dashboard.spec.ts': [
    ["toContain('Dashboard')", "toContain('Panel')"],
  ],
  'src/app/features/dashboard/dashboard.ts': [
    ["label: 'Users'", "label: 'Usuarios'"],
    ["label: 'Organizations'", "label: 'Organizaciones'"],
    ["label: 'Records'", "label: 'Registros'"],
    ["label: 'Revenue'", "label: 'Ingresos'"],
    ["title: 'New user registered'", "title: 'Nuevo usuario registrado'"],
    ["title: 'Organization updated'", "title: 'Organización actualizada'"],
    ["title: 'Settings changed'", "title: 'Ajustes modificados'"],
    ["detail: 'Application appearance'", "detail: 'Apariencia de la aplicación'"],
    ["time: '5 min ago'", "time: 'Hace 5 min'"],
    ["time: '18 min ago'", "time: 'Hace 18 min'"],
    ["time: '32 min ago'", "time: 'Hace 32 min'"],
  ],
  'src/app/features/users/users.html': [
    ['>Users</h1>', '>Usuarios</h1>'],
    [
      'Sample data: replace this table with the users of your product.',
      'Datos de ejemplo: reemplaza esta tabla por los usuarios de tu producto.',
    ],
    ['>Name</th>', '>Nombre</th>'],
    ['>Role</th>', '>Rol</th>'],
    ['>Status</th>', '>Estado</th>'],
    ["'Active' : 'Inactive'", "'Activo' : 'Inactivo'"],
  ],
  'src/app/features/users/users.ts': [
    ["role: 'Administrator'", "role: 'Administrador'"],
    ["role: 'Viewer'", "role: 'Lector'"],
  ],
  'src/app/features/users/users.spec.ts': [["toContain('Users')", "toContain('Usuarios')"]],
  'src/app/features/reports/reports.html': [
    ['>Reports</h1>', '>Informes</h1>'],
    [
      'Sample data: replace these cards with the reports of your product.',
      'Datos de ejemplo: reemplaza estas tarjetas por los informes de tu producto.',
    ],
    ['Last run:', 'Última ejecución:'],
  ],
  'src/app/features/reports/reports.spec.ts': [["toContain('Reports')", "toContain('Informes')"]],
  'src/app/features/reports/reports.ts': [
    ["name: 'Monthly summary'", "name: 'Resumen mensual'"],
    [
      "description: 'Totals and trends of the last 30 days.'",
      "description: 'Totales y tendencias de los últimos 30 días.'",
    ],
    ["lastRun: 'Today, 08:00'", "lastRun: 'Hoy, 08:00'"],
    ["name: 'Activity by user'", "name: 'Actividad por usuario'"],
    [
      "description: 'What each user did and when.'",
      "description: 'Qué hizo cada usuario y cuándo.'",
    ],
    ["lastRun: 'Yesterday, 18:30'", "lastRun: 'Ayer, 18:30'"],
    ["name: 'Growth'", "name: 'Crecimiento'"],
    [
      "description: 'New users and organizations per week.'",
      "description: 'Nuevos usuarios y organizaciones por semana.'",
    ],
    ["lastRun: '3 days ago'", "lastRun: 'Hace 3 días'"],
  ],
};

/** Traduce solo los rótulos de fábrica, sin alterar rutas ni rótulos personalizados. */
function translateNavigation(source: string): string {
  const file = parseSource(source);
  const tree = file
    .getVariableDeclaration('APP_NAVIGATION')
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  if (!tree) throw new Error('Could not find the "APP_NAVIGATION" tree.');
  const labels: Record<string, string> = { Management: 'Gestión', System: 'Sistema' };
  const titles: Record<string, [string, string]> = {
    home: ['Home', 'Inicio'],
    dashboard: ['Dashboard', 'Panel'],
    docs: ['Documentation', 'Documentación'],
    users: ['Users', 'Usuarios'],
    reports: ['Reports', 'Informes'],
    settings: ['Settings', 'Ajustes'],
    'settings-notifications': ['Notifications', 'Notificaciones'],
  };
  for (const group of tree.getElements().filter(Node.isObjectLiteralExpression)) {
    const label = stringProperty(group, 'label');
    const replacement = label ? labels[label] : undefined;
    if (replacement)
      group
        .getProperty('label')
        ?.asKind(SyntaxKind.PropertyAssignment)
        ?.setInitializer(quote(replacement));
    for (const item of group.getDescendantsOfKind(SyntaxKind.ObjectLiteralExpression)) {
      const id = stringProperty(item, 'id');
      const pair = id ? titles[id] : undefined;
      if (pair && stringProperty(item, 'title') === pair[0])
        item
          .getProperty('title')
          ?.asKind(SyntaxKind.PropertyAssignment)
          ?.setInitializer(quote(pair[1]));
    }
  }
  return file.getFullText();
}

export interface StoreDesignProject {
  targetDir: string;
  name: string;
  prefix: string;
}

/**
 * The design of the store in a backoffice for ecommerce (ADR-0030): the sections of its home (`storeSectionsProfile`), the
 * service that edits them inside the design preferences document, and the tab Apariencia para Ecommerce next to the
 * one of the backoffice, with the cards to drag and the live preview. The page of the application shell must be there:
 * a page the developer rewrote stops the stage before anything is written.
 */
export const storeDesignProfile = {
  requiredFiles: [
    ...storeSectionsProfile.requiredFiles,
    'src/app/features/store-appearance/store-appearance.ts',
    'src/app/features/store-appearance/store-appearance.html',
    'src/app/features/store-appearance/store-appearance.routes.ts',
    'src/app/features/image-library/image-library.ts',
    'src/app/features/image-library/image-library.html',
    'src/app/features/image-library/image-library.routes.ts',
    'src/app/features/preference-design/tabs/theme-tab.ts',
    'src/app/features/preference-design/tabs/theme-tab.html',
    'src/app/core/store-design/store-design.service.ts',
    'src/app/core/media/media-uploader.ts',
    'src/app/core/media/prepare-image.ts',
    'src/app/shared/utils/card-drag-reorder.ts',
    `${STORE_PAGE}/tabs/store-appearance-tab.ts`,
    `${STORE_PAGE}/tabs/store-appearance-tab.html`,
    `${STORE_PAGE}/store-appearance/section-fields.ts`,
    `${STORE_PAGE}/store-appearance/store-preview.ts`,
    `${STORE_PAGE}/store-appearance/section-items-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-products-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-products-editor.html`,
    `${STORE_PAGE}/store-appearance/store-products-editor.spec.ts`,
    `${STORE_PAGE}/store-appearance/image-field.ts`,
    `${STORE_PAGE}/store-appearance/image-tile.ts`,
    `${STORE_PAGE}/store-appearance/store-colors.ts`,
    `${STORE_PAGE}/store-appearance/store-color-select.ts`,
    'src/app/core/store-design/store-palette.service.ts',
    'src/app/core/store-design/store-palette.service.spec.ts',
    `${STORE_PAGE}/store-appearance/store-palette-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-palette-editor.html`,
    `${STORE_PAGE}/store-appearance/store-palette-editor.spec.ts`,
  ],

  async apply({ targetDir, name, prefix }: StoreDesignProject): Promise<void> {
    if (!(await pathExists(join(targetDir, `${PAGE_FILE}.ts`)))) {
      throw new RuntimeError(
        `The design preferences page (${PAGE}) is not in this project: the design of the store goes in it.`,
      );
    }
    for (const file of [
      'src/app/features/preference-design/tabs/theme-tab.ts',
      'src/app/features/preference-design/tabs/theme-tab.html',
    ]) {
      if (!(await pathExists(join(targetDir, file))))
        throw new RuntimeError(
          `The theme tab (${file}) is not in this project: the ecommerce palette belongs there.`,
        );
    }
    const planned = [
      ...(
        await Promise.all(
          Object.entries(SAMPLE_TRANSLATIONS).map(async ([file, translations]) =>
            (await pathExists(join(targetDir, file)))
              ? planEdit(targetDir, file, (text) =>
                  translations.reduce((current, [from, to]) => current.replaceAll(from, to), text),
                )
              : undefined,
          ),
        )
      ).filter((edit) => edit !== undefined),
      await planEdit(targetDir, `${PAGE_FILE}.ts`, initializeStorePaletteOnPreferencesPage),
      await planEdit(targetDir, 'src/app/app.routes.ts', (text) =>
        addRoutes(text, [
          {
            path: 'store-appearance',
            lazy: {
              file: '@features/store-appearance/store-appearance.routes',
              exportName: 'STORE_APPEARANCE_ROUTES',
            },
          },
          {
            path: 'image-library',
            lazy: {
              file: '@features/image-library/image-library.routes',
              exportName: 'IMAGE_LIBRARY_ROUTES',
            },
          },
        ]),
      ),
      await planEdit(
        targetDir,
        'src/app/features/app-shell/navigation/navigation.data.ts',
        (text) =>
          addNavigationItem(
            addNavigationItem(translateNavigation(text), {
              id: 'store-appearance',
              title: 'Apariencia Ecommerce',
              icon: 'Palette',
              link: '/store-appearance',
              group: 'Sistema',
              beforeId: 'settings',
            }),
            {
              id: 'image-library',
              title: 'Biblioteca de imágenes',
              icon: 'Image',
              link: '/image-library',
              group: 'Sistema',
              beforeId: 'settings',
            },
          ),
      ),
      await planEdit(targetDir, 'src/app/features/preference-design/tabs/theme-tab.ts', (text) =>
        addComponentImport(
          text,
          'ThemeTab',
          'StorePaletteEditor',
          '@features/store-appearance/store-appearance/store-palette-editor',
        ),
      ),
      await planEdit(targetDir, 'src/app/features/preference-design/tabs/theme-tab.html', (text) =>
        addStorePaletteToThemeTab(text, prefix),
      ),
    ];
    await storeSectionsProfile.apply({ targetDir, prefix });
    await copyBlueprint({
      source: BLUEPRINT,
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
    });
    await writeEdits(planned);
  },

  async plan(files: FilePlan): Promise<void> {
    for (const file of Object.keys(SAMPLE_TRANSLATIONS))
      if (await files.exists(file)) await files.edit(file);
    await files.edit(`${PAGE_FILE}.ts`);
    await files.edit('src/app/app.routes.ts');
    await files.edit('src/app/features/app-shell/navigation/navigation.data.ts');
    await files.edit('src/app/features/preference-design/tabs/theme-tab.ts');
    await files.edit('src/app/features/preference-design/tabs/theme-tab.html');
    await storeSectionsProfile.plan(files);
    await files.blueprint(BLUEPRINT);
  },
};
