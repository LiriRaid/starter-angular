# core

Infraestructura que usa toda la aplicación: proveedores y configuración globales,
interceptores, guardas de rutas, sesión, tema.

- Aquí nada sabe de una funcionalidad del negocio. La lógica del producto va en `features/`.
- `core` no importa nada de `features/` ni de `shared/`.
- Impórtalo con el alias `@core/*`.
