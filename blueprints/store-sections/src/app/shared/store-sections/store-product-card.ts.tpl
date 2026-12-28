import { NgTemplateOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject, input, linkedSignal } from '@angular/core';

import { SaButton, SaIcon } from '@shared/components';
import { formatStorePrice } from './section-content';
import { StorePhoto } from './store-photo';
import { STORE_CART_ADD, STORE_LIKES, STORE_PRODUCT_LINK, productKey, type StoreProduct, likeCount, sizePhoto } from './store-products';
import { SaTooltip } from '../components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '../components/sa-button/sa-native-button';

const HEART = 'M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z';

/**
 * Un producto para comprar: su foto con el «me gusta», las unidades que quedan y las variantes encima; marca, nombre y precio, la
 * cantidad y el botón de agregar al carrito. Sin unidades dice «Sin stock» y no se puede agregar.
 */
@Component({
  selector: '__PREFIX__-store-product-card',
  imports: [SaNativeButton, NgTemplateOutlet, SaButton, SaIcon, StorePhoto, SaTooltip],
  template: `
    <article class="store-card">
      <div class="store-card-photo" data-sk-dynamic data-sk-box [attr.data-sold-out]="soldOut() ? '' : null">
        @if (link) {
          <!-- El nombre es el enlace que se anuncia; la foto lo repite solo para el puntero. -->
          <a class="store-card-link" [href]="link.href(key())" tabindex="-1" aria-hidden="true" (click)="open($event)"><ng-container *ngTemplateOutlet="photo" /></a>
        } @else {
          <ng-container *ngTemplateOutlet="photo" />
        }
        <ng-template #photo>
          @if (photoShown(); as image) {
            <img [appStorePhoto]="image" [photoChange]="photoChange()" [alt]="product().name" [attr.loading]="priority() ? 'eager' : 'lazy'" [attr.fetchpriority]="priority() ? 'high' : null" />
          } @else {
            <span class="store-card-empty"><sa-icon name="Image" size="28" /></span>
          }
        </ng-template>
        <span class="store-card-stock" [class.is-out]="!available()">{{ available() ? available() + ' en stock' : 'Agotado' }}</span>
        <button sa-button type="button" class="store-card-like" [class.is-liked]="liked()" [attr.aria-pressed]="liked()" [attr.aria-label]="'Me gusta ' + product().name + (count() ? ' (' + count() + ')' : '')" (click)="likes.toggle(product().id)" saTooltip="Me gusta">
          <svg viewBox="0 0 24 24" [attr.fill]="liked() ? 'currentColor' : 'none'" stroke="currentColor" stroke-width="2" stroke-linejoin="round" aria-hidden="true"><path [attr.d]="heart" /></svg>
          @if (count()) {
            <span class="store-like-count" aria-hidden="true">{{ count() }}</span>
          }
        </button>
        @if (product().sizes.length) {
          <div class="store-card-sizes" role="group" [attr.aria-label]="'Variante de ' + product().name">
            @for (entry of product().sizes; track entry.size) {
              <button sa-button type="button" [class.is-selected]="entry.size === size()" [attr.aria-pressed]="entry.size === size()" [disabled]="entry.stock === 0" (click)="size.set(entry.size)">
                {{ entry.size }}
              </button>
            }
          </div>
        }
      </div>
      <div class="store-card-body">
        @if (product().brand) {
          <span class="store-card-brand" data-sk-dynamic>{{ product().brand }}</span>
        }
        <h3 class="store-card-name" data-sk-dynamic>@if (link) {<a [href]="link.href(key())" (click)="open($event)">{{ product().name }}</a>} @else {<span>{{ product().name }}</span>}</h3>
        <span class="store-card-price" data-sk-dynamic>{{ price() }}</span>
        <div class="store-card-buy" [attr.data-sold-out]="soldOut() ? '' : null">
          <div class="store-card-quantity" data-sk-dynamic data-sk-box="pill">
            <button sa-button type="button" [attr.aria-label]="'Una menos de ' + product().name" [disabled]="quantity() <= 1" (click)="step(-1)" saTooltip="Una menos"><sa-icon name="Minus" size="14" /></button>
            <input type="number" inputmode="numeric" min="1" [max]="available() || 1" [value]="quantity()" [disabled]="!available()" [attr.aria-label]="'Cantidad de ' + product().name" (change)="write($event)" />
            <button sa-button type="button" [attr.aria-label]="'Una más de ' + product().name" [disabled]="quantity() >= available()" (click)="step(1)" saTooltip="Una más"><sa-icon name="Plus" size="14" /></button>
          </div>
          <sa-button data-sk-dynamic data-sk-box="pill" styleClass="store-button store-card-add" icon="ShoppingCart" [label]="available() ? 'Añadir' : 'No disponible'" [ariaLabel]="available() ? 'Añadir ' + product().name + ' al carrito' : product().name + ': no disponible'" [disabled]="!available()" (onClick)="add()" />
        </div>
      </div>
    </article>
  `,
  styles: `
    :host {
      display: flex;
      min-width: 0;
    }

    .store-card {
      display: flex;
      min-width: 0;
      flex: 1;
      flex-direction: column;
      gap: 0.5rem;
    }

    .store-card-photo {
      position: relative;
      overflow: hidden;
      border-radius: 0.75rem;
      background: var(--store-soft);
    }

    .store-card-photo img,
    .store-card-empty {
      display: flex;
      width: 100%;
      aspect-ratio: 4 / 5;
      align-items: center;
      justify-content: center;
      object-fit: cover;
    }

    .store-card-link {
      display: block;
    }

    .store-card-name a {
      color: inherit;
    }

    .store-card-name a:hover {
      text-decoration: underline;
    }

    .store-card-stock {
      position: absolute;
      top: 0.5rem;
      left: 0.5rem;
      padding: 0.125rem 0.625rem;
      border-radius: 999px;
      font-size: var(--font-size-caption-2);
      font-weight: 600;
      color: var(--store-text);
      /* Un gris que sale de los dos colores de la tienda: se ve sobre una foto blanca y en oscuro sigue oscuro. */
      background: color-mix(in srgb, var(--store-text) 10%, var(--store-card));
    }

    /* Agotado: la foto se apaga; sigue llevando al producto. */
    .store-card-photo[data-sold-out] img {
      opacity: 0.45;
      filter: grayscale(0.7);
    }

    .store-card-stock.is-out {
      color: var(--store-button-text, #fff);
      background: var(--store-button-bg, var(--store-primary));
    }

    .store-card-like {
      position: absolute;
      top: 0.375rem;
      right: 0.375rem;
      display: flex;
      min-width: 2rem;
      height: 2rem;
      padding-inline: 0.3rem;
      gap: 0.2rem;
      cursor: pointer;
      align-items: center;
      justify-content: center;
      border-radius: 999px;
      color: var(--store-text);
      background: var(--store-card);
      transition: scale 0.18s ease-out;
    }

    /* Crece un poco al pasar el cursor o llegar con el teclado. */
    /* Con su número, el corazón pide aire a los lados. */
    .store-card-like:has(.store-like-count) {
      padding-inline: 0.625rem;
      gap: 0.3125rem;
    }

    .store-card-like:is(:hover, :focus-visible) {
      scale: 1.18;
    }

    .store-card-like.is-liked {
      color: #e11d48;
    }

    .store-like-count {
      font-size: var(--font-size-caption-1);
      font-weight: 700;
      color: var(--store-text);
    }

    .store-card-like svg {
      width: 1.375rem;
      height: 1.375rem;
    }

    .store-card-body {
      display: flex;
      flex: 1;
      flex-direction: column;
      gap: 0.25rem;
    }

    .store-card-brand {
      font-size: var(--font-size-caption-2);
      letter-spacing: 0.08em;
      text-transform: uppercase;
      color: var(--store-subtle);
    }

    .store-card-name {
      font-weight: 600;
    }

    .store-card-price {
      font-weight: 700;
    }

    .store-card-sizes {
      position: absolute;
      right: 0.375rem;
      bottom: 0.5rem;
      left: 0.375rem;
      display: flex;
      flex-wrap: wrap;
      justify-content: center;
      gap: 0.25rem;
    }

    .store-card-sizes button {
      min-width: 2rem;
      height: 1.75rem;
      padding-inline: 0.5rem;
      cursor: pointer;
      border: 1px solid var(--store-border);
      border-radius: 0.5rem;
      font-size: var(--font-size-caption-2);
      font-weight: 600;
      color: var(--store-text);
      background: var(--store-card);
    }

    .store-card-sizes button.is-selected {
      border-color: var(--store-primary);
      color: var(--store-button-text, #fff);
      background: var(--store-button-bg, var(--store-primary));
    }

    /* Agotada: tachada, con el fondo opaco para que se lea sobre la foto. */
    .store-card-sizes button:disabled {
      cursor: not-allowed;
      text-decoration: line-through;
      color: var(--store-subtle);
    }

    .store-card-buy {
      display: flex;
      flex-wrap: wrap;
      gap: 0.5rem;
      margin-top: auto;
    }

    .store-card-quantity {
      display: flex;
      height: 2.5rem;
      align-items: center;
      border: 1px solid var(--store-border);
      border-radius: 999px;
    }

    .store-card-quantity button {
      display: flex;
      width: 2rem;
      height: 100%;
      cursor: pointer;
      align-items: center;
      justify-content: center;
    }

    .store-card-quantity button:disabled {
      cursor: not-allowed;
      opacity: 0.35;
    }

    .store-card-quantity input {
      width: 2rem;
      text-align: center;
      font-weight: 600;
      color: inherit;
      background: transparent;
      appearance: textfield;
    }

    .store-card-quantity input::-webkit-inner-spin-button,
    .store-card-quantity input::-webkit-outer-spin-button {
      appearance: none;
    }

    /* El botón llena lo que deja la cantidad y nunca corta su texto: si no cabe a su lado, ocupa toda la fila. */
    .store-card-buy sa-button {
      display: flex;
      min-width: max-content;
      flex: 1;
    }

    .store-card-buy sa-button ::ng-deep .sa-btn {
      width: 100%;
    }

    /* Agotada, «No disponible» necesita el sitio: la cantidad (apagada) se estrecha. */
    .store-card-buy[data-sold-out] :is(button, input):not(.sa-btn) {
      width: 1.5rem;
    }

    .store-card-buy[data-sold-out] sa-button ::ng-deep .sa-btn {
      padding-inline: 0.75rem;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreProductCard {
  readonly product = input.required<StoreProduct>();
  /** Está entre las primeras que se ven: su foto se pide sin esperar. */
  readonly priority = input(false);
  protected readonly likes = inject(STORE_LIKES);
  private readonly addToCart = inject(STORE_CART_ADD);
  protected readonly heart = HEART;
  protected readonly link = inject(STORE_PRODUCT_LINK, { optional: true });
  protected readonly key = computed(() => productKey(this.product()));

  protected readonly price = computed(() => formatStorePrice(this.product().price));
  protected readonly liked = computed(() => this.likes.liked().has(this.product().id));
  protected readonly count = computed(() => likeCount(this.product(), this.likes));
  /** Cómo pasa a la foto de otra variante: lo elige la sección. */
  readonly photoChange = input('fade');
  /** La foto de la variante elegida. */
  protected readonly photoShown = computed(() => sizePhoto(this.product(), this.size()));
  /** La primera variante con unidades, hasta que se elija otra. */
  readonly size = linkedSignal(() => this.product().sizes.find((entry) => entry.stock > 0)?.size ?? '');
  /** Ninguna variante tiene unidades. */
  protected readonly soldOut = computed(() => !this.product().sizes.some((entry) => entry.stock > 0));
  /** Las unidades de la variante elegida; sin variantes con stock, ninguna. */
  protected readonly available = computed(() => this.product().sizes.find((entry) => entry.size === this.size())?.stock ?? 0);
  /** Vuelve a 1 al cambiar de variante. */
  readonly quantity = linkedSignal({ source: () => this.size(), computation: () => 1 });

  private clamp(value: number): number {
    return Math.min(Math.max(1, Math.floor(value) || 1), Math.max(1, this.available()));
  }

  /** Un clic normal cambia de página sin recargar; con Ctrl o el botón del medio, el navegador hace lo suyo. */
  protected open(event: MouseEvent): void {
    if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey) return;
    event.preventDefault();
    this.link!.open(this.key());
  }

  step(delta: number): void {
    this.quantity.set(this.clamp(this.quantity() + delta));
  }

  write(event: Event): void {
    const input = event.target as HTMLInputElement;
    this.quantity.set(this.clamp(Number(input.value)));
    input.value = String(this.quantity());
  }

  add(): void {
    if (this.available()) this.addToCart(this.product().id, this.size(), this.quantity());
  }
}
