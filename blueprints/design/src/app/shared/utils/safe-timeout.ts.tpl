import { DestroyRef } from '@angular/core';

/** Temporizador de un solo uso que se limpia al destruir el componente. Devuelve una función de cancelar. */
export function safeTimeout(handler: () => void, ms: number, destroyRef: DestroyRef): () => void {
  const id = setTimeout(handler, ms);
  const cancel = () => clearTimeout(id);
  destroyRef.onDestroy(cancel);
  return cancel;
}

/** Temporizador reprogramable que borra su llamada pendiente anterior y se cancela al destruir. */
export function createTimer(destroyRef: DestroyRef): {
  set: (handler: () => void, ms: number) => void;
  clear: () => void;
} {
  let id: ReturnType<typeof setTimeout> | null = null;

  const clear = () => {
    if (id !== null) {
      clearTimeout(id);
      id = null;
    }
  };

  destroyRef.onDestroy(clear);

  return {
    set: (handler: () => void, ms: number) => {
      clear();
      id = setTimeout(handler, ms);
    },
    clear,
  };
}
