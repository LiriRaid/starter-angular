import { Injectable } from '@angular/core';
import { gsap } from 'gsap';

interface Particle {
  x: number;
  y: number;
  radius: number;
  opacity: number;
  layer: 0 | 1 | 2;
}

interface GlowOrb {
  x: number;
  y: number;
  baseX: number;
  baseY: number;
  radius: number;
  opacity: number;
}

type QuickSetter = (value: number | string) => void;

/** Lo lejos que se unen dos partículas con una línea. */
const LINK_DISTANCE = 130;

/**
 * El fondo vivo del login: partículas del color primario que derivan en tres capas, unidas cuando se acercan, orbes de
 * luz que respiran y un brillo que sigue al puntero. Todo lo mueve GSAP sobre un `<canvas>`; se detiene con la pestaña
 * oculta y no arranca si la persona pidió menos movimiento.
 */
@Injectable()
export class LoginScene {
  private root?: HTMLElement;
  private canvas?: HTMLCanvasElement;
  private context?: CanvasRenderingContext2D;
  private particles: Particle[] = [];
  private orbs: GlowOrb[] = [];
  private width = 0;
  private height = 0;
  private color = '99,102,241';
  private frame = 0;
  private ticker?: () => void;
  private observer?: ResizeObserver;
  private glowX?: QuickSetter;
  private glowY?: QuickSetter;
  private glowOpacity?: QuickSetter;

  /** Arranca la escena sobre `canvas`; el brillo del puntero se pinta con las variables de `root`. */
  start(root: HTMLElement, canvas: HTMLCanvasElement): void {
    if (typeof window.matchMedia !== 'function' || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const context = canvas.getContext('2d');
    if (!context) return;
    this.root = root;
    this.canvas = canvas;
    this.context = context;
    this.glowX = gsap.quickSetter(root, '--mouse-x', '%') as QuickSetter;
    this.glowY = gsap.quickSetter(root, '--mouse-y', '%') as QuickSetter;
    this.glowOpacity = gsap.quickTo(root, '--mouse-glow-opacity', { duration: 0.28, ease: 'power2.out' }) as QuickSetter;
    gsap.set(root, { '--mouse-x': '50%', '--mouse-y': '50%', '--mouse-glow-opacity': 0 });
    this.readColor();
    this.resize();
    this.observer = new ResizeObserver(() => this.resize());
    if (canvas.parentElement) this.observer.observe(canvas.parentElement);
    this.play();
  }

  stop(): void {
    this.pause();
    this.observer?.disconnect();
    gsap.killTweensOf([...this.particles, ...this.orbs]);
    this.particles = [];
    this.orbs = [];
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

  private play(): void {
    if (this.ticker) return;
    this.ticker = () => this.draw();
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
    if (parts && parts.length >= 3) this.color = `${parts[0]},${parts[1]},${parts[2]}`;
  }

  private resize(): void {
    const canvas = this.canvas;
    const context = this.context;
    if (!canvas || !context) return;
    const ratio = window.devicePixelRatio || 1;
    this.width = canvas.parentElement?.clientWidth ?? window.innerWidth;
    this.height = canvas.parentElement?.clientHeight ?? window.innerHeight;
    canvas.width = this.width * ratio;
    canvas.height = this.height * ratio;
    canvas.style.width = `${this.width}px`;
    canvas.style.height = `${this.height}px`;
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    this.seed();
  }

  private seed(): void {
    gsap.killTweensOf([...this.particles, ...this.orbs]);
    const { width: w, height: h } = this;
    const count = Math.round(gsap.utils.clamp(60, 110, (w * h) / 8000));
    const radii = [1.2, 1.8, 2.6];
    this.particles = Array.from({ length: count }, (_, index) => {
      const layer = (index % 3) as Particle['layer'];
      return { x: gsap.utils.random(0, w), y: gsap.utils.random(0, h), radius: radii[layer]! + gsap.utils.random(-0.3, 0.3), opacity: gsap.utils.random(0.25, 0.75), layer };
    });
    for (const particle of this.particles) {
      this.drift(particle);
      gsap.to(particle, { opacity: gsap.utils.random(0.15, 0.85), duration: gsap.utils.random(3, 8), ease: 'sine.inOut', yoyo: true, repeat: -1 });
    }
    const r = Math.min(w, h) * 0.42;
    this.orbs = [
      [0.15, 0.22, 1.1, 0.13],
      [0.82, 0.68, 0.92, 0.11],
      [0.52, 0.06, 0.78, 0.09],
    ].map(([x, y, size, opacity]) => ({ x: w * x!, y: h * y!, baseX: w * x!, baseY: h * y!, radius: r * size!, opacity: opacity! }));
    for (const orb of this.orbs) this.breathe(orb);
  }

  private drift(particle: Particle): void {
    const travel = gsap.utils.random(80, 200);
    gsap.to(particle, {
      x: gsap.utils.clamp(8, this.width - 8, particle.x + gsap.utils.random(-travel, travel)),
      y: gsap.utils.clamp(8, this.height - 8, particle.y + gsap.utils.random(-travel, travel)),
      duration: gsap.utils.random(4, 11) / [0.7, 1, 1.35][particle.layer]!,
      ease: 'sine.inOut',
      onComplete: () => this.drift(particle),
    });
  }

  private breathe(orb: GlowOrb): void {
    const reach = gsap.utils.random(30, 70);
    gsap.to(orb, {
      x: orb.baseX + gsap.utils.random(-reach, reach),
      y: orb.baseY + gsap.utils.random(-reach, reach),
      opacity: gsap.utils.random(0.07, 0.18),
      duration: gsap.utils.random(8, 18),
      ease: 'sine.inOut',
      onComplete: () => this.breathe(orb),
    });
  }

  private draw(): void {
    const context = this.context;
    if (!context || !this.width || !this.height) return;
    if (++this.frame % 30 === 0) this.readColor();
    const rgb = this.color;
    context.clearRect(0, 0, this.width, this.height);
    for (const orb of this.orbs) {
      const gradient = context.createRadialGradient(orb.x, orb.y, 0, orb.x, orb.y, orb.radius);
      gradient.addColorStop(0, `rgba(${rgb},${orb.opacity})`);
      gradient.addColorStop(0.45, `rgba(${rgb},${(orb.opacity * 0.35).toFixed(3)})`);
      gradient.addColorStop(1, `rgba(${rgb},0)`);
      context.fillStyle = gradient;
      context.beginPath();
      context.arc(orb.x, orb.y, orb.radius, 0, Math.PI * 2);
      context.fill();
    }
    context.lineWidth = 0.8;
    for (let i = 0; i < this.particles.length; i++) {
      const a = this.particles[i]!;
      for (let j = i + 1; j < this.particles.length; j++) {
        const b = this.particles[j]!;
        const distance = Math.hypot(a.x - b.x, a.y - b.y);
        if (distance >= LINK_DISTANCE) continue;
        context.strokeStyle = `rgba(${rgb},${((1 - distance / LINK_DISTANCE) * 0.32).toFixed(3)})`;
        context.beginPath();
        context.moveTo(a.x, a.y);
        context.lineTo(b.x, b.y);
        context.stroke();
      }
    }
    for (const particle of this.particles) {
      const halo = context.createRadialGradient(particle.x, particle.y, 0, particle.x, particle.y, particle.radius * 3.5);
      halo.addColorStop(0, `rgba(${rgb},${(particle.opacity * 0.45).toFixed(3)})`);
      halo.addColorStop(1, `rgba(${rgb},0)`);
      context.fillStyle = halo;
      context.beginPath();
      context.arc(particle.x, particle.y, particle.radius * 3.5, 0, Math.PI * 2);
      context.fill();
      context.fillStyle = `rgba(${rgb},${particle.opacity.toFixed(3)})`;
      context.beginPath();
      context.arc(particle.x, particle.y, particle.radius, 0, Math.PI * 2);
      context.fill();
    }
  }
}
