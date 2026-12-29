/** The descriptions of `descriptions.ts` in Spanish, for the README of a project in that language. */
export const COMPONENT_DESCRIPTIONS_ES: Readonly<Record<string, string>> = {
  icon: 'Dibuja por su nombre un icono de Lucide o un SVG registrado en core/common/icons.',
  button: 'Botón con severidades, tamaños, icono, estado de carga, enlaces y onda al pulsar.',
  input:
    'Campo de texto con etiqueta, icono, mensaje de validación y variantes como etiquetas o teléfono.',
  textarea:
    'Campo de varias líneas con la etiqueta, el icono y la validación del input y alto automático.',
  checkbox: 'Casilla con estado indeterminado.',
  toggle: 'Interruptor de encendido y apagado.',
  select:
    'Lista desplegable con búsqueda, selección múltiple, avatares y presencia en sus opciones.',
  avatar:
    'Imagen o iniciales, con el punto de presencia (en línea, ausente, ocupado, invisible) cuando se pide.',
  divider: 'Separador horizontal o vertical, con contenido opcional.',
  skeleton:
    'Marcadores de carga sueltos; la tabla los usa cuando nadie anuncia sus filas. En una pantalla, usa `saSkeletonRegion`.',
  tooltip: 'Directiva de globo de ayuda para cualquier elemento.',
  modal: 'Diálogo modal con cabecera, pie y variantes.',
  drawer: 'Panel que entra deslizándose desde un borde de la pantalla.',
  toast: 'Avisos emergentes, encolados por el AlertService de shared/services.',
  tabs: 'Barra de pestañas con variantes, tamaños, avatares y globos de ayuda.',
  popover: 'Panel flotante o menú de acciones, con un disparador y anclas para subpaneles.',
  table:
    'Tabla de datos con paginación, carga perezosa, marcadores de carga, filas expandibles y plantillas.',
  search: 'Campo de búsqueda que puede plegarse a un botón.',
  datepicker: 'Selector de fecha con límite de rango y hora opcional.',
  'section-nav': 'Lista vertical de secciones para páginas del tipo ajustes.',
  'selectable-item': 'Fila seleccionable de una lista con título, subtítulo y color de acento.',
  'reorder-list': 'Lista cuyos elementos se reordenan arrastrando.',
  preview: 'Subida de imagen con vista previa y acción para quitarla.',
  'image-upload': 'Miniatura cuadrada que es el botón para subir o cambiar una imagen.',
  'media-preview': 'Visor de imágenes, video, audio y documentos en un modal.',
  'theme-color-picker': 'Selector del color primario y del de superficie del tema.',
  'weekly-schedule': 'Editor del horario de atención de cada día de la semana.',
  carousel:
    'Carrusel de imágenes o tarjetas, con reproducción automática y su avance, arrastre y vista a pantalla completa.',
  timeline: 'Hitos en orden sobre una línea, apilados o alternados a ambos lados.',
  'site-header':
    'Cabecera de un sitio público: marca, enlaces y acciones, fija o que se vuelve píldora al desplazar.',
  paginator:
    'Números de página con anterior y siguiente, el rango mostrado y las filas por página.',
  'skeleton-region':
    'Directiva que dibuja el marcador de carga de una región a partir de su propio marcado, filas incluidas.',
  'page-hero': 'Título, descripción y acciones en la parte superior de una página.',
  'kpi-grid': 'Cuadrícula de cifras con icono, etiqueta y variación, con su estado de carga.',
  donut: 'Gráfica de dona con segmentos y su leyenda.',
  'thread-find': 'Buscar en una conversación: resalta las coincidencias y recorre una por una.',
  'conversation-card':
    'Fila de una lista de conversaciones: contacto, vista previa, hora, estado y no leídos.',
  chip: 'Valor corto en una píldora de su color, con icono opcional: un estado, una etiqueta.',
};
