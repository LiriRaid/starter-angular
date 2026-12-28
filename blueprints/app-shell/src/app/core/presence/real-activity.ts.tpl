import { Observable } from 'rxjs';
import { throttleTime } from 'rxjs/operators';

const ACTIVITY_EVENTS = ['mousemove', 'mousedown', 'keydown', 'scroll', 'touchstart', 'click'] as const;

/**
 * La actividad de la persona en la pantalla: la que ocurre con la ventana en uso (visible y con foco) y un puntero que de
 * verdad cambió de sitio. No cuenta pasar el ratón por encima estando en otra ventana, ni los `mousemove` que el navegador
 * genera solo cuando algo cambia bajo un cursor quieto. Un aviso por segundo como máximo.
 */
export function realActivity$(document: Document): Observable<Event> {
  return new Observable<Event>((subscriber) => {
    let last: { x: number; y: number } | null = null;
    const onActivity = (event: Event): void => {
      if (document.hidden || !document.hasFocus()) return;
      if (event.type === 'mousemove') {
        const { screenX: x, screenY: y } = event as MouseEvent;
        const moved = last !== null && (x !== last.x || y !== last.y);
        last = { x, y };
        // El primero solo fija desde dónde se mide.
        if (!moved) return;
      }
      subscriber.next(event);
    };
    // Volver a la ventana no es actividad: el cursor pudo quedar donde estaba.
    const forget = (): void => {
      last = null;
    };
    for (const type of ACTIVITY_EVENTS) document.addEventListener(type, onActivity, { passive: true });
    document.defaultView?.addEventListener('focus', forget);
    return () => {
      for (const type of ACTIVITY_EVENTS) document.removeEventListener(type, onActivity);
      document.defaultView?.removeEventListener('focus', forget);
    };
  }).pipe(throttleTime(1_000));
}
