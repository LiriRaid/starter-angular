# styles

Las hojas de estilo globales de la aplicación, como las organiza la aplicación de referencia. Todo está
se importa desde `src/styles.css`, que es el único sitio que mirar para saber qué carga la aplicación, y
todos los archivos se llaman `*-styles.css`.

`styles.css` empieza con Tailwind CSS, la variante `dark` (sigue la clase `dark` que
`ThemeService` pone en `<html>`) y las capas de la cascada:

```css
@layer base, components, legacy-overrides, utilities;
```

Las hojas de componentes que tienen que ganar a una clase de utilidad van en `legacy-overrides`, que está antes de
`utilities`; mantén ese orden al añadir capas.

- `theme/theme-styles.css`: los valores de diseño. Los colores `--sa-*` que pone `ThemeService` y las
  variables `--app-*` que lee la aplicación (paneles, texto, bordes, barra lateral, colores de estado). Los valores claros
  están en `:root` y los oscuros en `.dark`. Cambia un color aquí, nunca en un componente.
- `typography/`: la escala tipográfica (`text-body-1-bold`, `text-caption-2-regular`, ...) como utilidades de Tailwind,
  y los ayudantes de color.
- `base-elements-styles.css`: la fuente (Inter, cargada desde `index.html`), los campos numéricos, los botones y el
  cambio entre temas.
- `mixins-styles.css`: selectores reutilizables como el resaltado al pasar por los elementos de la barra lateral.
- `scrollbar-styles.css`: la barra de desplazamiento.

Las animaciones no están aquí: viven en `src/app/shared/animations`.

## Qué tiene este proyecto

La lista de abajo se reescribe cada vez que se ejecuta algo que añade hojas de estilo (`sa add components`,
`sa add app-shell`, `sa add presence`); escribe tus notas fuera de ella.

<!-- as:generated -->
<!-- /as:generated -->
