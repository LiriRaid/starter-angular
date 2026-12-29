# docs

La documentación de Starter Angular dentro de la aplicación, al estilo de las guías de Angular: un menú lateral
y una página por tema. La primera es el boletín del proyecto (`/docs/bulletin`: arquitectura,
tecnologías y convenciones); después `/docs/getting-started`, `/docs/design-base`, `/docs/components`,
`/docs/app-shell` y `/docs/tutorials`). La página de bienvenida enlaza con ella.

- `docs.data.ts` guarda las páginas como datos: un título, un resumen y bloques (texto, encabezado, lista, código,
  nota, pasos). Añade o edita una página ahí; las rutas y el menú lateral leen la lista.
- `docs.routes.ts` declara una ruta por página, cargada de forma diferida desde `app.routes.ts` bajo `docs`.
- `docs.ts` / `docs.html` dibujan el menú lateral y la página que nombra la ruta.

Es la documentación del starter, no de tu producto: edítala, cámbiala por la tuya o
borra la carpeta `docs`, su ruta en `app.routes.ts`, su elemento en el árbol de navegación y las dos
tarjetas de `features/home/home.data.ts` que enlazan con ella.
