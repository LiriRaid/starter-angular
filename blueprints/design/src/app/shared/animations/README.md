# shared/animations

`animations.css` es la única hoja de estilo de las animaciones que comparte la aplicación. Se importa desde
`src/styles.css`, después del resto de estilos, así todas las clases de abajo están disponibles en cualquier sitio.

| Clase                                                      | Qué anima                                                                                 |
| ---------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| `fade-in-out-enter`, `fade-in-out-leave`                   | opacidad, 350 ms al entrar y 200 ms al salir                                              |
| `soft-fade-in-out-enter`, `soft-fade-in-out-leave`         | un fundido más corto y sutil                                                              |
| `route-transition`, `route-entering`                       | el fundido y la subida de 4 px de una página con ruta cuando aparece                      |
| `slide-in-out-enter`, `slide-in-out-leave`                 | un bloque de altura desconocida que se abre y cierra (un acordeón) al añadirlo o quitarlo |
| `slide-in-from-bottom-enter`, `slide-in-from-bottom-leave` | un panel que sube desde el borde inferior                                                 |
| `sa-collapse-grid`, `is-collapsed`                         | un bloque que siempre está en la página y se contrae a altura cero con una transición     |

Usa las clases `-enter` y `-leave` con `animate.enter` y `animate.leave` de Angular en contenido
que aparece y desaparece con `@if`:

<!-- prettier-ignore -->
```html
@if (open()) {
  <div animate.enter="fade-in-out-enter" animate.leave="fade-in-out-leave">...</div>
}
```

En contenido que siempre está, alterna `is-collapsed` en un envoltorio `sa-collapse-grid`:
Angular ejecuta `animate.enter` cada vez que se monta el elemento, incluida la primera carga de la página.

El fundido de rutas, la rejilla contraíble y la subida desde abajo se apagan solos para quien
pide menos movimiento (`prefers-reduced-motion: reduce`); haz lo mismo con las que añadas. Añade
las tuyas a este archivo, como un par de clases `-enter` y `-leave` con sus `@keyframes`, para que toda
la aplicación mantenga un mismo vocabulario de movimiento.
