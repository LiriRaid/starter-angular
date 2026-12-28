import { Injectable } from '@angular/core';
import { gsap } from 'gsap';

interface Particle {
  x: number;
  y: number;
  radius: number;
  opacity: number;
  layer: 0 | 1 | 2;
}

/** Dónde está un orbe de luz: GSAP mueve estos números y cada fotograma de la escena los lleva a su capa. */
interface Glow {
  element: HTMLElement;
  x: number;
  y: number;
  opacity: number;
}

type QuickSetter = (value: number | string) => void;

/** Lo lejos que se unen dos partículas con una línea. */
const LINK_DISTANCE = 120;
/** Las líneas van en unos pocos tonos: un trazo por tono, no uno por pareja. */
const LINK_SHADES = 4;
/** El fondo deriva despacio: con 30 fotogramas por segundo basta, aunque la pantalla refresque a 144. */
const FRAME_SECONDS = 1 / 30;
/** Cuánto espera la escena antes de arrancar: el primer pintado y la entrada no compiten con ella. */
const START_DELAY = 1;
/** El lado, en píxeles, del punto con halo que se copia por cada partícula. */
const SPRITE = 64;
/** Cuántos radios de la partícula alcanza su halo. */
const HALO = 3.5;

/**
 * El fondo vivo del login: partículas del color primario que derivan en tres capas, unidas cuando se acercan, orbes de
 * luz que respiran y un brillo que sigue al puntero. Las partículas van sobre un `<canvas>` y los orbes son capas que
 * solo se desplazan; los dos cambian al mismo ritmo, así lo que hay encima se vuelve a componer 30 veces por segundo y no
 * a cada refresco. Arranca cuando la entrada ya pasó (y aparece con un fundido), se detiene con la pestaña oculta y no
 * arranca si la persona pidió menos movimiento.
 */
@Injectable()
export class LoginScene {
  private root?: HTMLElement;
  private canvas?: HTMLCanvasElement;
  private context?: CanvasRenderingContext2D;
  private particles: Particle[] = [];
  private glows: Glow[] = [];
  private sprite?: HTMLCanvasElement;
  private width = 0;
  private height = 0;
  private color = '99,102,241';
  private drawn = 0;
  private frames = 0;
  private starting?: gsap.core.Tween;
  private ticker?: (time: number) => void;
  private observer?: ResizeObserver;
  private glowX?: QuickSetter;
  private glowY?: QuickSetter;
  private glowOpacity?: QuickSetter;

  /** Prepara la escena sobre `canvas`; el brillo del puntero se pinta con las variables de `root`. */
  start(root: HTMLElement, canvas: HTMLCanvasElement): void {
    if (typeof window.matchMedia !== 'function' || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    this.root = root;
    this.canvas = canvas;
    this.glowX = gsap.quickSetter(root, '--mouse-x', '%') as QuickSetter;
    this.glowY = gsap.quickSetter(root, '--mouse-y', '%') as QuickSetter;
    this.glowOpacity = gsap.quickTo(root, '--mouse-glow-opacity', { duration: 0.28, ease: 'power2.out' }) as QuickSetter;
    gsap.set(root, { '--mouse-x': '50%', '--mouse-y': '50%', '--mouse-glow-opacity': 0 });
    this.starting = gsap.delayedCall(START_DELAY, () => this.begin());
  }

  stop(): void {
    this.starting?.kill();
    this.pause();
    this.observer?.disconnect();
    gsap.killTweensOf([...this.particles, ...this.glows]);
    this.particles = [];
    this.glows = [];
    this.context?.clearRect(0, 0, this.width, this.height);
    this.context = undefined;
  }

  /** La pestaña se oculta o vuelve: la escena se detiene o sigue donde estaba. */
  visibility(hidden: boolean): void {
    if (!this.context) return;
    if (hidden) this.pause();
    else this.play();
  }

  pointer(event: MouseEvent): void {
    if (!this.root || !this.glowX || !this.glowY) return;
    const box = this.root.getBoundingClientRect();
    this.glowX(((event.clientX - box.left) / box.width) * 100);
    this.glowY(((event.clientY - box.top) / box.height) * 100);
    this.glowOpacity?.(1);
  }

  leave(): void {
    this.glowOpacity?.(0);
  }

  private begin(): void {
    const root = this.root;
    const context = this.canvas?.getContext('2d');
    if (!root || !context) return;
    this.context = context;
    this.readColor();
    this.resize();
    this.observer = new ResizeObserver(() => this.resize());
    if (this.canvas?.parentElement) this.observer.observe(this.canvas.parentElement);
    this.glows = Array.from(root.querySelectorAll<HTMLElement>('[data-login-orb]'), (element) => ({ element, x: 0, y: 0, opacity: 0.8 }));
    for (const glow of this.glows) this.breathe(glow);
    root.classList.add('is-scene-ready');
    this.play();
  }

  private play(): void {
    if (this.ticker) return;
    this.ticker = (time) => this.draw(time);
    gsap.ticker.add(this.ticker);
  }

  private pause(): void {
    if (!this.ticker) return;
    gsap.ticker.remove(this.ticker);
    this.ticker = undefined;
  }

  /** Las partículas toman el color primario del tema (el `color` del canvas), también cuando la persona lo cambia. */
  private readColor(): void {
    if (!this.canvas) return;
    const parts = getComputedStyle(this.canvas).color.match(/\d+/g);
    const color = parts && parts.length >= 3 ? `${parts[0]},${parts[1]},${parts[2]}` : this.color;
    if (color === this.color && this.sprite) return;
    this.color = color;
    this.sprite = this.paintSprite();
  }

  /** El punto con su halo, pintado una vez por color y copiado por cada partícula. */
  private paintSprite(): HTMLCanvasElement {
    const sprite = document.createElement('canvas');
    sprite.width = sprite.height = SPRITE;
    const context = sprite.getContext('2d');
    if (!context) return sprite;
    const center = SPRITE / 2;
    const halo = context.createRadialGradient(center, center, 0, center, center, center);
    halo.addColorStop(0, `rgba(${this.color},0.45)`);
    halo.addColorStop(1, `rgba(${this.color},0)`);
    context.fillStyle = halo;
    context.fillRect(0, 0, SPRITE, SPRITE);
    context.fillStyle = `rgb(${this.color})`;
    context.beginPath();
    context.arc(center, center, center / HALO, 0, Math.PI * 2);
    context.fill();
    return sprite;
  }

  private resize(): void {
    const canvas = this.canvas;
    const context = this.context;
    if (!canvas || !context) return;
    const width = canvas.parentElement?.clientWidth ?? window.innerWidth;
    const height = canvas.parentElement?.clientHeight ?? window.innerHeight;
    if (width === this.width && height === this.height) return;
    // Un fondo difuso no gana nada con más de 1,5 píxeles por punto, y en pantallas densas cuesta el triple.
    const ratio = Math.min(window.devicePixelRatio || 1, 1.5);
    this.width = width;
    this.height = height;
    canvas.width = width * ratio;
    canvas.height = height * ratio;
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    this.seed();
  }

  private seed(): void {
    gsap.killTweensOf(this.particles);
    const { width: w, height: h } = this;
    const count = Math.round(gsap.utils.clamp(28, 70, (w * h) / 16000));
    const radii = [1.2, 1.8, 2.6];
    this.particles = Array.from({ length: count }, (_, index) => {
      const layer = (index % 3) as Particle['layer'];
      return { x: gsap.utils.random(0, w), y: gsap.utils.random(0, h), radius: radii[layer]! + gsap.utils.random(-0.3, 0.3), opacity: gsap.utils.random(0.25, 0.7), layer };
    });
    for (const particle of this.particles) {
      this.drift(particle);
      gsap.to(particle, { opacity: gsap.utils.random(0.15, 0.75), duration: gsap.utils.random(3, 8), ease: 'sine.inOut', yoyo: true, repeat: -1 });
    }
  }

  private drift(particle: Particle): void {
    const travel = gsap.utils.random(80, 200);
    gsap.to(particle, {
      x: gsap.utils.clamp(8, this.width - 8, particle.x + gsap.utils.random(-travel, travel)),
      y: gsap.utils.clamp(8, this.height - 8, particle.y + gsap.utils.random(-travel, travel)),
      duration: gsap.utils.random(5, 13) / [0.7, 1, 1.35][particle.layer]!,
      ease: 'sine.inOut',
      onComplete: () => this.drift(particle),
    });
  }

  private breathe(glow: Glow): void {
    gsap.to(glow, {
      x: gsap.utils.random(-60, 60),
      y: gsap.utils.random(-60, 60),
      opacity: gsap.utils.random(0.6, 1),
      duration: gsap.utils.random(8, 18),
      ease: 'sine.inOut',
      onComplete: () => this.breathe(glow),
    });
  }

  private draw(time: number): void {
    const context = this.context;
    if (!context || !this.sprite || !this.width || !this.height) return;
    // El margen absorbe el vaivén del reloj: sin él, a 60 Hz se saltarían dos fotogramas en lugar de uno.
    if (time - this.drawn < FRAME_SECONDS - 0.004) return;
    this.drawn = time;
    if (++this.frames % 30 === 0) this.readColor();
    for (const glow of this.glows) {
      glow.element.style.transform = `translate3d(${glow.x.toFixed(1)}px, ${glow.y.toFixed(1)}px, 0)`;
      glow.element.style.opacity = glow.opacity.toFixed(3);
    }
    context.clearRect(0, 0, this.width, this.height);
    const links = Array.from({ length: LINK_SHADES }, () => new Path2D());
    for (let i = 0; i < this.particles.length; i++) {
      const a = this.particles[i]!;
      for (let j = i + 1; j < this.particles.length; j++) {
        const b = this.particles[j]!;
        const distance = Math.hypot(a.x - b.x, a.y - b.y);
        if (distance >= LINK_DISTANCE) continue;
        const link = links[Math.min(LINK_SHADES - 1, Math.floor((1 - distance / LINK_DISTANCE) * LINK_SHADES))]!;
        link.moveTo(a.x, a.y);
        link.lineTo(b.x, b.y);
      }
    }
    context.lineWidth = 0.8;
    links.forEach((link, shade) => {
      context.strokeStyle = `rgba(${this.color},${(((shade + 0.5) / LINK_SHADES) * 0.26).toFixed(3)})`;
      context.stroke(link);
    });
    for (const particle of this.particles) {
      const size = particle.radius * HALO;
      context.globalAlpha = particle.opacity;
      context.drawImage(this.sprite, particle.x - size, particle.y - size, size * 2, size * 2);
    }
    context.globalAlpha = 1;
  }
}
