# navigation

`navigation.data.ts` es el único árbol de navegación de la aplicación: grupos, elementos e hijos.
Los títulos de página y las migas ya lo leen; la barra lateral lo leerá con la estructura de la aplicación.

- Añade un elemento con un `id`, un `title` y el `link` absoluto de su ruta. `children` se anida a cualquier
  profundidad. `hidden` deja un elemento fuera de la barra lateral, pero sigue teniendo título y migas.
- Los enlaces son cadenas simples. Las rutas se quedan en el `<feature>.routes.ts` de cada feature; `app.routes.ts`
  solo las carga.
- Los servicios viven en `core/navigation` y reciben el árbol por `provideNavigation(...)` en
  `app.config.ts`, así que `core` nunca importa de aquí.
