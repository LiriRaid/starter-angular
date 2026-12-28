# shared

Piezas reutilizables sin conocimiento del negocio.

- `components/`: componentes de interfaz reutilizables, exportados desde `components/index.ts` (`@shared/components`).
  Un componente que usa una sola feature se queda en esa feature.
- Directivas, pipes, utilidades y modelos se añaden aquí solo cuando los usan dos o más features.
- `shared` puede importar de `core/`, nunca de `features/`.
- Importa con el alias `@shared/*`.
