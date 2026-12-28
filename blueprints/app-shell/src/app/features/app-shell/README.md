# app-shell

La estructura de la aplicación: la disposición que enmarca cada página. Empieza como la aplicación de referencia:
una barra lateral ancha que flota, con la cabecera y el contenido flotando también. La estructura tiene más
de una disposición y el administrador cambia entre ellas en ejecución, desde la página de preferencias
de diseño.

```
app-shell/
  layout/
    main/                 la ruta de la disposición: barra lateral + cabecera + la página (<router-outlet>)
    empty/                una disposición sin adornos, para páginas como un inicio de sesión
    header/               botón de la barra lateral, migas de pan (o el buscador de las compactas), selector de color
                          y modo claro u oscuro
    sidebar/              marca, buscador, el árbol de navegación y el menú del usuario; sidebar-rail/ es la
                          versión compacta: el logotipo y el icono sobre el texto de cada página
    design-update-notice/ el aviso que dice a los usuarios que el diseño cambió, con un botón para recargar
    enums/                SidebarStatus (expandida, contraída)
  components/breadcrumb/  migas de pan de la página actual, con un menú para las que no caben
  providers/              provideLayout(tree, state): lo que la disposición necesita en app.ts; provideAppSearch:
                          de dónde salen los resultados del buscador
  services/               LayoutService (estado de la barra lateral, móvil), el estado de las carpetas, menús
  navigation/             el árbol de navegación: lo leen los títulos, las migas y la barra lateral
```

- La barra lateral dibuja `navigation/navigation.data.ts`. Añade ahí una página y aparece, con sus
  migas y su título (`sa generate feature <name>` hace ambas cosas por ti).
- `app.ts` provee la disposición (`provideLayout`) y `app.routes.ts` carga cada página dentro de la
  ruta de disposición `Main`. Para mostrar una página sin la estructura, añade fuera de ella una ruta que cargue `Empty`.
- El menú de usuario muestra a la persona de la sesión (`core/session`), abre «Mis sesiones»
  (`shared/sessions`) y las cierra. La cabecera tiene la campana de notificaciones y la barra lateral los
  contadores de lo pendiente (`shared/inbox/pending.service.ts`).
- «Preferencias de Diseño» en el menú de usuario abre `/preference-design` (`features/preference-design`):
  una página con las pestañas Apariencia, Tema, UI y Otros cuyos cambios se aplican en tiempo real. La lógica está
  `core/design-preferences`.
- **La disposición es una variante, no un juego de archivos.** Cada una combina tres rasgos (compacta,
  flotante, transparente). `DesignPreferencesService.layoutTraits()` es una señal que leen los componentes
  (`Sidebar.compact`, `Header.compact`) y los mismos rasgos están en `html`, donde
  `src/styles/features/layout-modes-styles.css` los lee. `compact-joined` y `floating-wide` están
  construidas; las demás se muestran como en construcción. Las compactas muestran un buscador en la cabecera
  en lugar de las migas, y el menú del usuario (con su presencia) va en la cabecera en vez de la barra lateral. Por debajo de 1024 px todas usan el mismo cajón.
- **El buscador** (en la barra lateral, y en la cabecera de las compactas) abre una lista de resultados
  bajo el campo mientras escribes, y va al elegido con un clic o con las flechas y
  Enter. Los resultados vienen de `APP_SEARCH_SOURCE`: por defecto, las páginas del árbol de navegación. Para
  buscar en tus productos, pedidos u otra cosa, provee tu propia fuente después de `provideLayout` en
  `app.ts`. La función recibe el término y devuelve `SaSearchResult`s (`id`, `title`, `subtitle`,
  `icon`, `link`) como lista, promesa u observable:

  ```ts
  provideAppSearch(() => {
    const products = inject(ProductsApi);
    return (term) => products.search(term).pipe(map((list) => list.map((p) => ({ id: p.id, title: p.name, subtitle: p.sku, link: `/products/${p.id}` }))));
  }),
  ```

- Lo que guarda el administrador lo conserva tu servidor, no el navegador, y los usuarios conectados
  reciben un aviso para recargar: `docs/design-preferences.md` explica cómo conectarlo.
- El menú del usuario tiene su estado (en línea, ausente, ocupado, invisible) y los avatares pueden mostrar el
  punto de presencia; ver `core/presence`.
- `features/home` es la página de inicio (`home.data.ts` guarda sus tarjetas y enlaces): edítala o cámbiala
  por la tuya.
- Por ahora la estructura es solo del lado del cliente: lee `window` mientras se construye.
