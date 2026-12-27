// Marca el modo claro u oscuro antes del primer pintado, con lo que la persona eligió o lo que pide su equipo.
(function () {
  var root = document.documentElement;
  var stored = null;
  try {
    stored = localStorage.getItem('__PROJECT_NAME__:theme-mode');
  } catch (error) {
    // Con el almacenamiento bloqueado, manda el equipo.
  }
  var mode = stored === 'dark' || stored === 'light' ? stored : window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  root.classList.toggle('dark', mode === 'dark');
  root.style.backgroundColor = 'var(--app-shell-bg, ' + (mode === 'dark' ? '#0a0a0a' : '#e5e5e5') + ')';
})();
