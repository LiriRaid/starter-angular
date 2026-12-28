# features

Una carpeta por capacidad del negocio. Los nombres de las carpetas deben decir qué hace el producto.

Una feature guarda todo lo que le pertenece:

```
features/<feature>/
  <feature>.ts / .html / .css      main component
  <feature>.routes.ts              exports <FEATURE>_ROUTES, loaded lazily from app.routes.ts
  models/ services/ utils/         según lo que necesite la feature
  validators/ modals/ drawers/
```

- Una feature importa de `core/` y `shared/`, nunca de otra feature. Lo que dos features
  necesitan pasa a `shared/`.
- La estructura de la aplicación (disposición, barra lateral, cabecera) vive en `features/app-shell` cuando se añade.
- Importa con el alias `@features/*`.
