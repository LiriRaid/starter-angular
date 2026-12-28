import { NgTemplateOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, computed, effect, inject, input, model, output, signal, untracked, viewChild } from '@angular/core';

import { MEDIA_SITE_PAGES, mediaFolderOptions, productFolderOptions, type MediaFolderOption } from '@shared/media-library/media-folder';
import { ProductsService } from '@shared/products/products.service';
import { MEDIA_LIBRARY, type MediaSummary } from '@shared/media-library/media-library';
import type { MediaAsset } from '@shared/media-library/media-uploader';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaButton, SaInput, SaMediaPreview } from '@shared/components';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

const PAGE_SIZE = 24;
const SEARCH_DELAY_MS = 300;

/**
 * Las imágenes ya subidas, por páginas y la más nueva primero, con búsqueda por nombre y, en `site-images`, un filtro por
 * carpeta. En `pick` elegir una imagen la entrega (`picked`); en `manage` cada una trae su botón para pedir borrarla
 * (`removeRequested`): quien la aloja confirma, borra y la quita con `drop`.
 */
@Component({
  selector: '__PREFIX__-media-grid',
  imports: [SaNativeButton, NgTemplateOutlet, SaButton, SaInput, SaMediaPreview, SaSkeletonRegion],
  templateUrl: './media-grid.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MediaGrid {
  private readonly library = inject(MEDIA_LIBRARY);
  private readonly sitePages = inject(MEDIA_SITE_PAGES);
  // Las carpetas de productos salen de sus tipos; sin catálogo (otra pantalla, una prueba) quedan las fijas.
  private readonly catalog = inject(ProductsService, { optional: true });

  readonly bucket = input<MediaAsset['bucket']>('site-images');
  /** La carpeta que filtra la lista; `null` muestra todas. */
  readonly folder = model<string | null>(null);
  readonly mode = input<'pick' | 'manage'>('pick');
  readonly inputId = input('media-search');

  readonly picked = output<MediaAsset>();
  readonly removeRequested = output<MediaAsset>();

  readonly assets = signal<readonly MediaAsset[]>([]);
  readonly next = signal<string | null>(null);
  readonly loading = signal(false);
  readonly loadingMore = signal(false);
  readonly failed = signal(false);
  /** Falló pedir la página siguiente: la lista que ya se ve se queda y se avisa debajo. */
  readonly loadMoreFailed = signal(false);
  protected readonly text = signal('');
  /**
   * Las carpetas que se ofrecen: las fijas y las páginas del diseño, en su orden y con su nombre, de modo que renombrar, mover o
   * borrar una página cambia el filtro al instante. La carpeta de una página que ya no existe sigue ofreciéndose mientras tenga
   * imágenes cargadas, para que no queden huérfanas.
   */
  protected readonly chips = computed<readonly MediaFolderOption[]>(() => {
    const products = this.bucket() === 'product-images';
    // En productos, las carpetas de los tipos de producto, por orden alfabético; una categoría con fotos sale con las de más.
    const types = (this.catalog?.options() ?? []).filter((option) => option.kind === 'type').map((option) => option.name).sort((a, b) => a.localeCompare(b, 'es'));
    const known = products ? productFolderOptions(types) : mediaFolderOptions(this.sitePages());
    const extra = [...new Set(this.assets().map((asset) => asset.folder))]
      .filter((folder) => !known.some((option) => option.value === folder))
      .sort()
      .map((folder) => ({ value: folder, label: folder }));
    return [...known, ...extra];
  });
  /** La imagen que se ve en grande; `null` con la vista cerrada. */
  protected readonly previewing = signal<MediaAsset | null>(null);
  private readonly tiles = viewChild<ElementRef<HTMLUListElement>>('tiles');
  /** Cuántas imágenes caben por fila ahora; 0 mientras no se ha podido medir. */
  readonly columns = signal(0);
  /** Lo que se pide con «Cargar más»: filas completas, al menos una página. */
  private readonly pageSize = computed(() => (this.columns() > 1 ? Math.min(48, this.columns() * Math.ceil(PAGE_SIZE / this.columns())) : PAGE_SIZE));
  private readonly skeleton = inject(SkeletonRowsService);
  /** Cuántas imágenes hay en cada carpeta, para no dibujar recuadros de las que no existen. */
  private readonly totals = signal<MediaSummary | null>(null);
  /** Tantos recuadros como imágenes hay, sin pasar de una página; de una búsqueda no se sabe: cuatro. */
  protected readonly skeletons = computed(() => {
    const folder = this.folder();
    const products = this.bucket() === 'product-images';
    const hint = this.skeleton.figures('images', { site: 8, products: 8 });
    const known = this.text() ? 4 : folder ? (this.totals()?.perFolder?.[`${this.bucket()}/${folder}`] ?? 0) : products ? (this.totals()?.products ?? hint.products) : (this.totals()?.site ?? hint.site);
    return Array.from({ length: Math.min(known, 24) }, (_, index) => index);
  });

  /** Cada petición nueva invalida las anteriores: una respuesta lenta de una búsqueda vieja no pisa la actual. */
  private request = 0;
  private timer: ReturnType<typeof setTimeout> | undefined;

  constructor() {
    inject(DestroyRef).onDestroy(() => clearTimeout(this.timer));
    void this.count();
    // Las carpetas de producto salen de los tipos y las categorías.
    effect(() => {
      const catalog = this.catalog;
      if (catalog && this.bucket() === 'product-images' && !untracked(() => catalog.loaded())) void catalog.load().catch(() => undefined);
    });
    effect(() => {
      this.bucket();
      this.folder();
      untracked(() => void this.reload());
    });
    effect((onCleanup) => {
      const list = this.tiles()?.nativeElement;
      if (!list || typeof ResizeObserver === 'undefined') return;
      const observer = new ResizeObserver(() => this.columns.set(getComputedStyle(list).gridTemplateColumns.split(' ').filter(Boolean).length));
      observer.observe(list);
      onCleanup(() => observer.disconnect());
    });
    // Mientras haya más, la última fila no queda a medias: se pide lo que le falta.
    effect(() => {
      const columns = this.columns();
      const over = columns > 1 ? this.assets().length % columns : 0;
      if (!over || !this.next() || this.loading() || this.loadingMore() || this.loadMoreFailed()) return;
      untracked(() => void this.loadMore(columns - over));
    });
  }

  protected folderLabel(folder: string): string {
    return this.chips().find((option) => option.value === folder)?.label ?? folder;
  }

  protected kilobytes(bytes: number): string {
    return `${Math.max(1, Math.round(bytes / 1024))} kB`;
  }

  protected onSearch(text: string): void {
    clearTimeout(this.timer);
    // La lista de ahora es de la búsqueda anterior: lo que esté en camino se descarta y no se ofrece seguir con su cursor.
    this.request++;
    this.next.set(null);
    this.text.set(text.trim());
    this.timer = setTimeout(() => void this.reload(), SEARCH_DELAY_MS);
  }

  /** Sin totales la lista se ve igual, solo que el skeleton no adivina las carpetas. */
  private async count(): Promise<void> {
    try {
      this.totals.set((await this.library.summary?.()) ?? null);
    } catch {
      this.totals.set(null);
    }
  }

  /** Vuelve a pedir la lista desde la primera página. */
  async reload(): Promise<void> {
    const request = ++this.request;
    this.loading.set(true);
    this.loadingMore.set(false);
    this.failed.set(false);
    this.loadMoreFailed.set(false);
    this.assets.set([]);
    this.next.set(null);
    try {
      const page = await this.library.list(this.query(null));
      if (request !== this.request) return;
      this.assets.set(page.assets);
      this.next.set(page.next);
    } catch {
      if (request === this.request) this.failed.set(true);
    } finally {
      if (request === this.request) this.loading.set(false);
    }
  }

  async loadMore(limit = this.pageSize()): Promise<void> {
    const cursor = this.next();
    if (!cursor || this.loadingMore()) return;
    const request = this.request;
    this.loadingMore.set(true);
    this.loadMoreFailed.set(false);
    try {
      const page = await this.library.list(this.query(cursor, limit));
      if (request !== this.request) return;
      this.assets.update((current) => [...current, ...page.assets]);
      this.next.set(page.next);
    } catch {
      if (request === this.request) this.loadMoreFailed.set(true);
    } finally {
      if (request === this.request) this.loadingMore.set(false);
    }
  }

  /** Quita de la lista una imagen que ya se borró, sin volver a pedirla. */
  drop(id: string): void {
    this.assets.update((current) => current.filter((asset) => asset.id !== id));
    void this.count();
    // Si se vació la lista y todavía hay más, se vuelve a pedir desde el principio en vez de dejarla vacía.
    if (this.assets().length === 0 && this.next()) void this.reload();
  }

  private query(cursor: string | null, limit = PAGE_SIZE) {
    const bucket = this.bucket();
    return { bucket, folder: this.folder() ?? undefined, text: this.text(), cursor, limit };
  }
}
