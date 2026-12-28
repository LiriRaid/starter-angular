import { ChangeDetectionStrategy, Component, computed, inject, input, linkedSignal, output, untracked, type OutputEmitterRef } from '@angular/core';

import { SaButton, SaIcon } from '@shared/components';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { formatStorePrice } from './section-content';
import { StoreAnimate } from './store-animate';
import { brandPath } from './store-brand-view';
import { StorePhoto } from './store-photo';
import { StoreProductCard } from './store-product-card';
import { pendingProduct, type StoreProduct, STORE_LIKES, likeCount } from './store-products';
import { STORE_IMAGE } from './store-image';
import { SaTooltip } from '../components/sa-tooltip/sa-tooltip.directive';
import { SaNativeButton } from '../components/sa-button/sa-native-button';

/** La variante y las unidades que se quieren llevar. */
export interface ProductChoice {
  readonly size: string;
  readonly quantity: number;
}

/**
 * La ficha de un producto: sus fotos, precio, variantes y descripción, y otras que también se pueden llevar. Solo la dibuja:
 * quien la usa trae los datos y hace lo que se pide (la tienda, de verdad; la vista previa, de muestra).
 */
@Component({
  selector: '__PREFIX__-store-product-view',
  imports: [SaNativeButton, SaButton, SaIcon, SaSkeletonRegion, StoreAnimate, StorePhoto, StoreProductCard, SaTooltip],
  templateUrl: './store-product-view.html',
  styleUrl: './store-product-view.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreProductView {
  protected readonly sized = inject(STORE_IMAGE);
  readonly product = input<StoreProduct | null>(null);
  readonly related = input<readonly StoreProduct[]>([]);
  /** El producto ya no está; sin producto ni esto, todavía se está leyendo. */
  readonly missing = input(false);
  readonly failed = input(false);
  readonly liked = input(false);
  private readonly likes = inject(STORE_LIKES);
  protected readonly count = computed(() => {
    const item = this.product();
    return item ? likeCount(item, this.likes) : 0;
  });

  readonly add = output<ProductChoice>();
  readonly buy = output<ProductChoice>();
  readonly like = output<void>();
  readonly retry = output<void>();
  /** Se pulsó un enlace de la ruta: quién navega lo decide el que la usa. */
  readonly go = output<string>();

  /** La foto que se ve en grande: la de la variante elegida, también cuando cambia sola porque la otra se agotó. */
  protected readonly photo = linkedSignal({ source: () => `${this.product()?.id}/${this.size()}`, computation: () => untracked(() => this.photoOfSize(this.size())) });
  /** La primera variante con unidades. La mismo producto leída otra vez conserva la que se eligió, mientras quede alguna. */
  protected readonly size = linkedSignal<StoreProduct | null, string>({
    source: () => this.product(),
    computation: (product, previous) => {
      const inStock = product?.sizes.filter((entry) => entry.stock > 0) ?? [];
      const kept = previous?.source && previous.source.id === product?.id && inStock.some((entry) => entry.size === previous.value);
      return kept ? previous.value : (inStock[0]?.size ?? '');
    },
  });
  protected readonly inStock = (entry: { readonly stock: number }): boolean => entry.stock > 0;
  protected readonly available = computed(() => this.product()?.sizes.find((entry) => entry.size === this.size())?.stock ?? 0);
  protected readonly quantity = linkedSignal({ source: () => `${this.product()?.id}/${this.size()}`, computation: () => 1 });
  protected readonly price = computed(() => formatStorePrice(this.product()?.price ?? 0));

  protected readonly brandPath = brandPath;
  /** Las sugeridas se están buscando. */
  readonly suggesting = input(false);
  /** Todavía no se sabe qué producto es. */
  protected readonly pending = computed(() => !this.product() && !this.missing() && !this.failed());
  /** El producto que se dibuja: la de verdad o, mientras llega, una de relleno que da la forma. */
  protected readonly shown = computed(() => this.product() ?? (this.pending() ? pendingProduct(0) : null));
  protected readonly placeholders = [1, 2, 3, 4].map(pendingProduct);

  /** La foto que va con una variante: la de su mismo lugar, o la primera. */
  private photoOfSize(size: string): number {
    const at = this.product()?.sizes.findIndex((entry) => entry.size === size) ?? -1;
    return at >= 0 && this.product()!.images[at] ? at : 0;
  }

  /** Ver una foto marca su variante, si le quedan unidades. */
  protected pickPhoto(at: number): void {
    const entry = this.product()?.sizes[at];
    if (entry && entry.stock > 0) this.size.set(entry.size);
    this.photo.set(at);
  }

  protected step(delta: number): void {
    this.quantity.set(Math.min(Math.max(1, this.quantity() + delta), Math.max(1, this.available())));
  }

  protected choose(to: OutputEmitterRef<ProductChoice>): void {
    if (this.available()) to.emit({ size: this.size(), quantity: this.quantity() });
  }

  protected navigate(event: MouseEvent, path: string): void {
    if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey) return;
    event.preventDefault();
    this.go.emit(path);
  }
}
