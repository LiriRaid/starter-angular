# navigation

Infraestructura que convierte el árbol de navegación en títulos de página y migas de pan.

- `navigation.types.ts` — el árbol (`NavigationGroup`, `NavigationItem`).
- `navigation.utils.ts` — funciones puras: encontrar el elemento de una URL y construir sus migas.
- `navigation.tokens.ts` / `navigation.providers.ts` — `provideNavigation(tree, { appName })` registra
  el árbol, `NavigationTitleStrategy` y `BreadcrumbService`.
- El árbol vive en `features/app-shell/navigation/navigation.data.ts`; `core` lo recibe
  por `NAV_TREE_TOKEN` y nunca lo importa.
