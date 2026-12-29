# shared/components

Componentes de interfaz reutilizables sin conocimiento del negocio. Son la parte genérica de la aplicación
de referencia, renombrada con el prefijo `sa-`, y son tuyos: edítalos con libertad.

Impórtalos desde el barril, nunca desde la carpeta de un componente:

```ts
import { SaButton, SaIcon } from '@shared/components';
```

```html
<sa-button label="Save" icon="Check" (onClick)="save()" />
```

Cada carpeta guarda un componente con su plantilla, hoja de estilo y prueba. Un componente puede importar los
que necesite (`sa-button` dibuja su icono con `sa-icon`), así que una carpeta que borres puede usarla otro
componente. Las hojas de estilo que no son de un solo componente (`src/styles/components`) se importan desde
`styles.css`, que solo importa las de los componentes que existen.

Un componente que usa una sola feature se queda en esa feature (`sa generate component <name> --feature
<feature>`); `sa generate component <name> --shared` crea uno aquí y lo exporta desde el barril.

## Qué tiene este proyecto

La lista de abajo se reescribe cada vez que se añaden componentes (`sa add components`); escribe tus notas
fuera de ella.

<!-- as:generated -->

- `sa-avatar`: Imagen o iniciales, con el punto de presencia (en línea, ausente, ocupado, invisible) cuando se pide.
- `sa-button`: Botón con severidades, tamaños, icono, estado de carga, enlaces y onda al pulsar.
- `sa-chip`: Un valor corto en una píldora de su color, con icono opcional.
- `sa-carousel`: Carrusel de imágenes o tarjetas, con reproducción automática y su avance, arrastre y vista a pantalla completa.
- `sa-checkbox`: Casilla con estado indeterminado.
- `sa-datepicker`: Selector de fecha con límite de rango y hora opcional.
- `sa-divider`: Separador horizontal o vertical, con contenido opcional.
- `sa-drawer`: Panel que entra deslizándose desde un borde de la pantalla.
- `sa-icon`: Dibuja por su nombre un icono de Lucide o un SVG registrado en core/common/icons.
- `sa-image-upload`: Miniatura cuadrada que es el botón para subir o cambiar una imagen.
- `sa-input`: Campo de texto con etiqueta, icono, mensaje de validación y variantes como etiquetas o teléfono.
- `sa-media-preview`: Visor de imágenes, video, audio y documentos en un modal.
- `sa-modal`: Diálogo modal con cabecera, pie y variantes.
- `sa-paginator`: Qué registros se muestran, los botones de página y el tamaño; lo usan `sa-table` y las listas largas.
- `sa-popover`: Panel flotante o menú de acciones, con un disparador y anclas para subpaneles.
- `sa-preview`: Subida de imagen con vista previa y acción para quitarla.
- `sa-reorder-list`: Lista cuyos elementos se reordenan arrastrando.
- `sa-search`: Campo de búsqueda que puede plegarse a un botón.
- `sa-section-nav`: Lista vertical de secciones para páginas del tipo ajustes.
- `sa-select`: Lista desplegable con búsqueda, selección múltiple, avatares y presencia en sus opciones.
- `sa-selectable-item`: Fila seleccionable de una lista con título, subtítulo y color de acento.
- `sa-site-header`: Cabecera de un sitio público: marca, enlaces y acciones, fija o que se vuelve píldora al desplazar.
- `sa-skeleton`: Marcadores de carga sueltos; la tabla los usa cuando nadie anuncia sus filas. En una pantalla, usa `saSkeletonRegion`.
- `sa-table`: Tabla de datos con paginación, carga perezosa, marcadores de carga, filas expandibles y plantillas.
- `sa-tabs`: Barra de pestañas con variantes, tamaños, avatares y globos de ayuda.
- `sa-textarea`: Campo de varias líneas con la etiqueta, el icono y la validación del input y alto automático.
- `sa-theme-color-picker`: Selector del color primario y del de superficie del tema.
- `sa-timeline`: Hitos en orden sobre una línea, apilados o alternados a ambos lados.
- `sa-toast`: Avisos emergentes, encolados por el AlertService de shared/services.
- `sa-toggle`: Interruptor de encendido y apagado.
- `sa-tooltip`: Directiva de globo de ayuda para cualquier elemento.
- `sa-weekly-schedule`: Editor del horario de atención de cada día de la semana.

<!-- /as:generated -->

## Añadidos en este proyecto

- `sa-conversation-card` y `sa-thread-find`: piezas de Conversaciones y Buzón. Las que conocen el negocio (el
  redactor y el panel de contacto) están en `shared/inbox`.
- `palette-editor`: los colores de una paleta, cada uno activo o no, y el formulario para añadir otro.
- `sa-page-hero` y `sa-kpi-grid`: la cabecera y las cifras de una pantalla de administración.
- `sa-donut`: gráfica de anillo.
- `sa-skeleton-region`: el skeleton de las pantallas: la vista real, con una barra del largo de cada dato mientras carga.
