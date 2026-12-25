import { ChangeDetectionStrategy, Component, InjectionToken, computed, inject, input, signal, type Signal } from '@angular/core';

import { DEFAULT_PAGES, type StorePage } from '@shared/store-design/store-pages';
import { SaButton } from '@shared/components/sa-button/sa-button';
import { SaIcon } from '@shared/components/sa-icon/sa-icon';

/** Las páginas de la tienda como están hoy: de ahí salen las direcciones, que el admin puede cambiar. */
export const STORE_PAGES = new InjectionToken<Signal<readonly StorePage[]>>('STORE_PAGES', {
  providedIn: 'root',
  factory: () => signal(DEFAULT_PAGES),
});

/** Lo que se ve donde todavía no hay productos: un icono, qué pasa y a dónde seguir. */
@Component({
  selector: '__PREFIX__-store-empty',
  imports: [SaButton, SaIcon],
  template: `
    <div class="store-empty-box">
      <span class="store-empty-icon" aria-hidden="true"><sa-icon [name]="icon()" size="28" /></span>
      <p class="store-empty-title">{{ title() }}</p>
      <p class="store-empty-text">{{ text() }}</p>
      @if (actionLabel()) {
        <sa-button styleClass="store-button" [href]="href()" [label]="actionLabel()" trailingIcon="ArrowRight" trailingIconSize="16" />
      }
    </div>
  `,
  styles: `
    .store-empty-box {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.5rem;
      padding: 2.5rem 1.25rem;
      border: 1px dashed var(--store-border);
      border-radius: 1rem;
      text-align: center;
      background: var(--store-card);
    }

    .store-empty-icon {
      display: flex;
      width: 3.5rem;
      height: 3.5rem;
      align-items: center;
      justify-content: center;
      border-radius: 999px;
      color: var(--store-primary);
      background: var(--store-soft);
    }

    .store-empty-title {
      font-weight: 700;
    }

    .store-empty-text {
      max-width: 28rem;
      margin-bottom: 0.5rem;
      color: var(--store-muted);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreEmpty {
  readonly icon = input('ShoppingCart');
  readonly title = input('Pronto habrá productos');
  readonly text = input('Estamos preparando lo nuevo. Vuelve en unos días.');
  readonly actionLabel = input('');
  /** A qué página lleva el botón. */
  readonly page = input<'home' | 'store'>('home');
  private readonly pages = inject(STORE_PAGES);
  protected readonly href = computed(() => `/${this.pages().find((page) => page.id === this.page())?.slug ?? this.page()}`);
}
