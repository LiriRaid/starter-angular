/* Hojas del reporte: el encabezado se queda pegado arriba al bajar. `clip` recorta las esquinas sin crear otra zona de
   desplazamiento, que es lo que impediría pegarlo, y el fondo es opaco para que las filas no se vean detrás. */
__PREFIX__-report-table sa-table .sa-table-container {
  overflow: clip;
}

__PREFIX__-report-table sa-table .sa-table-head > tr > th {
  position: sticky;
  top: 0;
  z-index: 1;
  /* El tinte de la cabecera sobre el color del panel: el borde lleva transparencia y solo mezclado no tapa. */
  --head-tint: color-mix(in srgb, var(--app-border-color) 20%, transparent);
  background: linear-gradient(var(--head-tint), var(--head-tint)), var(--app-panel-bg);
}
