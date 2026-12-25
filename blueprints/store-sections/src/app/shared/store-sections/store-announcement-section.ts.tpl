import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, afterNextRender, computed, effect, inject, input, linkedSignal, signal, untracked } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { settingItems } from './section-content';

/** Cada mitad de la marquesina lleva al menos estos avisos, para ser más ancha que la pantalla. */
const HALF = 6;
/** Lo que dura a la vista cada aviso cuando salen de uno en uno. */
const TURN = 5000;

/**
 * Una franja delgada con uno o varios avisos, cada uno con su enlace. Como marquesina corren todos en fila; si no, sale uno a
 * la vez y cambia cada pocos segundos (se detiene al señalarla o al entrar con el teclado).
 */
@Component({
  selector: '__PREFIX__-store-announcement-section',
  template: `
    <div class="store-announcement" [attr.data-marquee]="marquee() ? '' : null" (pointerenter)="pointed.set(true)" (pointerleave)="pointed.set(false)" (focusin)="focused.set(true)" (focusout)="focused.set(false)">
      <div class="store-announcement-track">
        @for (entry of entries(); track $index; let index = $index) {
          <p class="store-announcement-item" [attr.aria-hidden]="index >= messages().length ? 'true' : null" [hidden]="turning() && index !== current()">
            @if (entry['message']) {
              <span>{{ entry['message'] }}</span>
            }
            @if (entry['linkLabel'] && entry['linkHref']) {
              <a class="store-link" [href]="entry['linkHref']" [attr.tabindex]="index >= messages().length ? -1 : null">{{ entry['linkLabel'] }}</a>
            }
          </p>
        }
      </div>
    </div>
  `,
  styles: `
    .store-announcement {
      overflow: hidden;
      padding: 0.625rem 0;
      border-radius: 0.75rem;
      font-weight: 600;
      color: var(--store-chosen-text, var(--store-on-primary));
      background: var(--store-primary);
    }

    /* Sin marquesina y con menos movimiento salen todos: uno debajo de otro. */
    .store-announcement-track {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.25rem;
    }

    .store-announcement-item {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: center;
      gap: 0.25rem 0.75rem;
      padding-inline: 1.5rem;
      text-align: center;
    }

    .store-announcement-item[hidden] {
      display: none;
    }

    .store-announcement[data-marquee] .store-announcement-track {
      width: max-content;
      flex-direction: row;
      gap: 0;
    }

    .store-announcement[data-marquee] .store-announcement-item {
      flex-wrap: nowrap;
      white-space: nowrap;
    }

    /* Un punto separa los avisos que corren. */
    .store-announcement[data-marquee] .store-announcement-item::after {
      margin-left: 2.25rem;
      content: '•';
      font-size: 1.9em;
      line-height: 0.5;
      opacity: 0.6;
    }

    @media (prefers-reduced-motion: reduce) {
      .store-announcement[data-marquee] .store-announcement-track {
        width: auto;
        flex-direction: column;
        gap: 0.25rem;
      }

      .store-announcement[data-marquee] .store-announcement-item::after {
        content: none;
      }

      .store-announcement[data-marquee] .store-announcement-item[aria-hidden='true'] {
        display: none;
      }

      .store-announcement[data-marquee] .store-announcement-item {
        flex-wrap: wrap;
        white-space: normal;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreAnnouncementSection {
  readonly section = input.required<StoreSection>();
  protected readonly marquee = computed(() => this.section().settings['animation'] === 'marquee');
  protected readonly messages = computed(() => settingItems(this.section(), 'messages').filter((entry) => entry['message'] || entry['linkLabel']));
  /** Los avisos; en la marquesina, repetidos hasta llenar dos mitades iguales. */
  protected readonly entries = computed(() => {
    const messages = this.messages();
    if (!this.marquee() || !messages.length) return messages;
    const times = Math.ceil(HALF / messages.length) * 2;
    return Array.from({ length: times }, () => messages).flat();
  });

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly ready = signal(false);
  /** Se está señalando o tiene el foco: con cualquiera de los dos, el aviso no cambia. */
  protected readonly pointed = signal(false);
  protected readonly focused = signal(false);
  private readonly reduced = signal(false);
  /** De uno en uno solo si hay varios y no corren como marquesina ni se pidió menos movimiento. */
  protected readonly turning = computed(() => !this.marquee() && !this.reduced() && this.messages().length > 1);
  protected readonly current = linkedSignal({ source: () => this.messages().length, computation: () => 0 });
  private stop: (() => void) | null = null;
  private run = 0;

  constructor() {
    afterNextRender(() => {
      this.reduced.set(!!this.host.nativeElement.ownerDocument.defaultView?.matchMedia?.('(prefers-reduced-motion: reduce)').matches);
      this.ready.set(true);
    });
    effect(() => {
      if (!this.ready()) return;
      const marquee = this.marquee();
      this.entries();
      untracked(() => void this.move(marquee));
    });
    effect((onCleanup) => {
      if (!this.ready() || !this.turning()) return;
      const timer = setInterval(() => {
        if (!this.pointed() && !this.focused()) this.current.update((index) => (index + 1) % this.messages().length);
      }, TURN);
      onCleanup(() => clearInterval(timer));
    });
    inject(DestroyRef).onDestroy(() => {
      this.run++;
      this.stop?.();
    });
  }

  private async move(marquee: boolean): Promise<void> {
    this.stop?.();
    this.stop = null;
    const run = ++this.run;
    const track = this.host.nativeElement.querySelector<HTMLElement>('.store-announcement-track');
    if (!marquee || !track || this.reduced()) return;
    const { gsap } = await import('gsap');
    if (run !== this.run) return;
    // La misma velocidad haya los avisos que haya: 30 s por cada doce.
    const tween = gsap.fromTo(track, { xPercent: 0 }, { xPercent: -50, duration: (30 * this.entries().length) / (HALF * 2), ease: 'none', repeat: -1 });
    this.stop = () => {
      tween.kill();
      gsap.set(track, { clearProps: 'transform' });
    };
  }
}
