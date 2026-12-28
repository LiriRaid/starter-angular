import { Directive, ElementRef, afterRenderEffect, inject, input, untracked } from '@angular/core';

import { STORE_IMAGE } from './store-image';

/** Lo que lleva el marco mientras la foto llega (`store-motion.css` le dibuja el hueco). */
const LOADING = 'is-photo-loading';

/** Lo que lleva la foto que ya llegó; antes de arrancar la app lo pone el script del `<head>` de la tienda. */
const ARRIVED = 'data-arrived';

/** Lo que dura el paso de una foto a otra. */
const TIMING: KeyframeAnimationOptions = { duration: 250, easing: 'ease-out' };

/**
 * Una foto de la tienda que aparece suave: mientras llega, su marco enseña un hueco animado. Lo que mandó el servidor y ya
 * está cargado se deja como está, sin parpadeo. Al cambiar por otra (otra variante, otra miniatura), la que se ve sigue ahí
 * hasta que la nueva está descargada, y entonces pasa a ella como diga `photoChange`: `fade`, `slide`, `zoom` o `none`.
 */
@Directive({
  selector: 'img[appStorePhoto]',
  host: { class: 'store-photo', '[attr.src]': 'first()', '(load)': 'arrived()', '(error)': 'settled()' },
})
export class StorePhoto {
  readonly appStorePhoto = input.required<string>();
  /** A cuántos px de ancho se ve, contando pantallas densas. */
  readonly photoWidth = input(480);
  readonly photoChange = input('fade');
  private readonly sized = inject(STORE_IMAGE);

  private readonly image = inject<ElementRef<HTMLImageElement>>(ElementRef).nativeElement;
  private initial: string | null = null;
  /** La última foto pedida: una anterior que llegue tarde ya no vale. */
  private wanted = '';
  /** La copia de la anterior que todavía se está yendo. */
  private leaving: HTMLImageElement | null = null;

  /** La primera sale con el HTML, también el del servidor; las siguientes las pone el efecto. */
  protected first(): string {
    return (this.initial ??= this.sized(this.appStorePhoto(), this.photoWidth()));
  }

  constructor() {
    // Después de pintar, y solo en el navegador: entonces se sabe si la foto ya estaba.
    afterRenderEffect(() => {
      const next = this.sized(this.appStorePhoto(), this.photoWidth());
      untracked(() => this.show(next));
    });
  }

  private show(next: string): void {
    const previous = this.wanted || this.initial;
    this.wanted = next;
    if (next === previous) {
      this.checkArrival();
      return;
    }
    // Se volvió a la que sigue en pantalla: no hay a qué pasar.
    if (next === this.image.getAttribute('src')) return;
    const kind = this.photoChange();
    const { defaultView: view, documentElement: root } = this.image.ownerDocument;
    const still = kind === 'none' || root.getAttribute('data-animations') === 'off' || view?.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    if (still || typeof this.image.animate !== 'function') {
      this.image.setAttribute('src', next);
      this.checkArrival();
      return;
    }
    const coming = new Image();
    coming.onload = coming.onerror = () => {
      if (this.wanted === next) this.pass(next, kind);
    };
    coming.src = next;
  }

  /** La nueva se pone debajo y una copia de la anterior, encima, se va. */
  private pass(next: string, kind: string): void {
    const image = this.image;
    const view = image.ownerDocument.defaultView!;
    this.leaving?.remove();
    // La copia se coloca respecto a su marco: sin esto podría salir corrida, por ejemplo dentro de una tabla.
    const frame = image.parentElement;
    if (frame && (view.getComputedStyle(frame).position || 'static') === 'static') frame.style.position = 'relative';
    const old = (this.leaving = image.cloneNode() as HTMLImageElement);
    old.alt = '';
    old.setAttribute('aria-hidden', 'true');
    Object.assign(old.style, { position: 'absolute', top: `${image.offsetTop}px`, left: `${image.offsetLeft}px`, width: `${image.offsetWidth}px`, height: `${image.offsetHeight}px`, margin: '0', pointerEvents: 'none' });
    image.after(old);
    image.setAttribute('src', next);
    if (kind === 'slide') image.animate([{ transform: 'translateX(100%)' }, { transform: 'none' }], TIMING);
    if (kind === 'zoom') image.animate([{ transform: 'scale(1.08)' }, { transform: 'none' }], TIMING);
    const leave = old.animate(kind === 'slide' ? [{ transform: 'none' }, { transform: 'translateX(-100%)' }] : [{ opacity: view.getComputedStyle(old).opacity || 1 }, { opacity: 0 }], TIMING);
    leave.onfinish = () => old.remove();
  }

  protected arrived(): void {
    this.image.setAttribute(ARRIVED, '');
    this.settled();
  }

  protected settled(): void {
    this.image.parentElement?.classList.remove(LOADING);
  }

  /** La que ya estaba cargada se marca sin esperar aviso; la que no, deja su marco en hueco. Una rota no cuenta. */
  private checkArrival(): void {
    if (!this.image.complete) this.image.parentElement?.classList.add(LOADING);
    else if (this.image.naturalWidth) this.arrived();
    else this.settled();
  }
}
