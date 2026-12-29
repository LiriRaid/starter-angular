/* global window, document, localStorage */
(function () {
  var root = document.documentElement;
  var shown = root.getAttribute('data-store-mode');
  var wanted = null;
  try {
    var stored = localStorage.getItem('store-mode');
    if (root.hasAttribute('data-visitor-switch') && (stored === 'light' || stored === 'dark')) {
      wanted = stored;
    }
  } catch {
    // Un almacén de preferencias bloqueado no debe impedir el primer pintado.
  }
  var preferred = root.getAttribute('data-store-preferred-mode');
  if (
    !wanted &&
    root.hasAttribute('data-visitor-switch') &&
    (preferred === 'light' || preferred === 'dark')
  )
    wanted = preferred;
  if (!wanted && (root.hasAttribute('data-store-system') || !shown)) {
    wanted =
      window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches
        ? 'dark'
        : 'light';
  }
  wanted = wanted || shown || 'light';
  root.classList.toggle('dark', wanted === 'dark');
  root.style.colorScheme = wanted;
  root.style.backgroundColor =
    root.getAttribute('data-store-bg-' + wanted) || (wanted === 'dark' ? '#161412' : '#fbfaf8');
})();

// Cada foto de la tienda que llega queda marcada, también antes de que arranque la app: hasta entonces su hueco lleva el
// color del tema y no el blanco del producto.
document.addEventListener?.(
  'load',
  (event) => {
    if (event.target?.classList?.contains('store-photo'))
      event.target.setAttribute('data-arrived', '');
  },
  true,
);

// Si tu CDN no puede reducir una foto (tope del plan, desactivado), se pide como está guardada.
document.addEventListener?.(
  'error',
  (event) => {
    const image = event.target;
    if (image?.tagName !== 'IMG' || (image.currentSrc || image.src).indexOf('/cdn-cgi/image/') < 0)
      return;
    const stored = (url) => {
      const at = url.indexOf('/cdn-cgi/image/');
      const source = at < 0 ? -1 : url.indexOf('/https://', at);
      return source < 0 ? url : url.slice(source + 1);
    };
    // Dentro de <picture> manda el <source>: se cambian las dos.
    if (image.parentElement?.tagName === 'PICTURE') {
      for (const source of image.parentElement.querySelectorAll('source'))
        source.srcset = stored(source.srcset);
    }
    // Solo si cambia: volver a poner la misma dirección la pediría sin fin.
    if (stored(image.src) !== image.src) image.src = stored(image.src);
  },
  true,
);
