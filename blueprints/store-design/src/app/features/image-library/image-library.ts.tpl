import { ChangeDetectionStrategy, Component, DestroyRef, computed, inject, signal, viewChild } from '@angular/core';
import { InMemoryMediaStore } from '@shared/media-library/in-memory-media.store';
import { FormsModule } from '@angular/forms';

import { uploadImages, type MediaBatchSummary } from './media-batch';
import { mediaFolderOptions } from '@shared/media-library/media-folder';
import { MEDIA_LIBRARY, MediaInUseError, type MediaSummary } from '@shared/media-library/media-library';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import { MEDIA_UPLOADER, type MediaAsset } from '@shared/media-library/media-uploader';
import { IMAGE_TYPES } from '@shared/media-library/prepare-image';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { SaButton, SaIcon, SaModal, SaSelect, SaTabs, type SaTab } from '@shared/components';
import { MediaGrid } from '@shared/media-library/media-grid';
import { ProductUploadDialog } from './product-upload-dialog';
import { FilePreviews, addFiles } from './file-previews';
import { UploadProgress } from './upload-progress';
import { AlertService } from '@shared/services/alert.service';

/**
 * La biblioteca de imágenes: las del sitio y las de los productos, con búsqueda y, en las del sitio, filtro por carpeta.
 * Las del sitio se suben varias a la vez a una carpeta: nunca reemplaza, solo cuenta las que ya estaban y nombra las que chocan
 * de nombre. Las de productos se suben con sus datos (categoría, precio, variante y unidades) y crean el producto. Borrar pide confirmación; si una sección publicada o el borrador guardado todavía la usan, se dice y no se borra.
 */
@Component({
  selector: '__PREFIX__-image-library',
  imports: [FilePreviews, FormsModule, MediaGrid, ProductUploadDialog, SaButton, SaIcon, SaKpiGrid, SaModal, SaPageHero, SaSelect, SaTabs, UploadProgress],
  templateUrl: './image-library.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ImageLibrary {
  private readonly alerts = inject(AlertService);
  private readonly library = inject(MEDIA_LIBRARY);
  /** La biblioteca de ejemplo: lo subido se pierde al recargar, y la página lo dice. */
  protected readonly sample = this.library instanceof InMemoryMediaStore;
  private readonly uploader = inject(MEDIA_UPLOADER);
  private readonly design = inject(StoreDesignService);
  private readonly grid = viewChild.required(MediaGrid);
  private readonly stop = new AbortController();

  private readonly skeleton = inject(SkeletonRowsService);
  private readonly totals = signal<MediaSummary | null>(null);
  private readonly counting = signal(true);
  protected readonly loadingTotals = computed(() => this.counting() && !this.totals());
  protected readonly kpis = computed<readonly SaKpi[]>(() => {
    const totals = this.totals() ?? (this.counting() ? this.skeleton.figures('images', { site: 0, products: 0, bytes: 0, folders: 0 }) : null);
    const size = totals ? `${(totals.bytes / (1024 * 1024)).toFixed(1)} MB` : '—';
    return [
      { label: 'Imágenes del sitio', value: totals?.site ?? '—', meta: totals ? `En ${totals.folders} ${totals.folders === 1 ? 'carpeta' : 'carpetas'}` : '', icon: 'Images', live: true },
      { label: 'De productos', value: totals?.products ?? '—', meta: 'Una por foto', icon: 'Tag' },
      { label: 'Espacio usado', value: size, meta: totals ? `${totals.site + totals.products} ${totals.site + totals.products === 1 ? 'archivo' : 'archivos'}` : '', icon: 'Images', live: true },
      { label: 'Carpetas', value: totals?.folders ?? '—', meta: 'Del sitio', icon: 'Folder' },
    ];
  });

  constructor() {
    inject(DestroyRef).onDestroy(() => this.stop.abort());
    void this.count();
  }

  /** Los totales son un dato aparte de la lista: si fallan, las imágenes se ven igual. */
  private async count(): Promise<void> {
    try {
      this.totals.set((await this.library.summary?.()) ?? null);
    } catch {
      this.totals.set(null);
    } finally {
      this.counting.set(false);
    }
  }

  protected readonly tabs: readonly SaTab[] = [
    { id: 'site-images', label: 'Sitio' },
    { id: 'product-images', label: 'Productos' },
  ];
  protected readonly bucket = signal<MediaAsset['bucket']>('site-images');
  /** La imagen que se pidió borrar y espera la confirmación. */
  protected readonly target = signal<MediaAsset | null>(null);
  protected readonly deleting = signal(false);
  /** Lo que se dice de una imagen que algo todavía usa, antes de intentar borrarla y si el servidor la rechaza. */
  protected readonly inUseMessage = 'Todavía la usa un producto, una sección publicada, los ajustes de la tienda, el borrador guardado o un pedido. Las fotos que salen en pedidos se conservan; si es de otro sitio, quítala de ahí y vuelve a intentarlo.';
  protected readonly error = signal('');

  protected readonly accept = IMAGE_TYPES.join(',');
  /** Las carpetas del sitio salen de las páginas; las de productos se eligen por categoría en su diálogo. */
  protected readonly folderOptions = computed(() => [...mediaFolderOptions(this.design.pages())]);
  /** El diálogo «Subir productos» de la pestaña Productos. */
  protected readonly addingProducts = signal(false);
  /** El modal «Subir imágenes» de la pestaña Sitio y las fotos elegidas en él. */
  protected readonly addingImages = signal(false);
  protected readonly picked = signal<readonly File[]>([]);
  /** La carpeta de `site-images` donde se guardan las imágenes que se suben. */
  protected readonly uploadFolder = signal('home');
  protected readonly uploading = signal(false);
  protected readonly progress = signal<{ readonly done: number; readonly total: number; readonly step: number } | null>(null);
  protected readonly summary = signal<MediaBatchSummary | null>(null);
  protected readonly summaryLines = computed(() => {
    const result = this.summary();
    if (!result) return [];
    const lines: string[] = [];
    const saved = result.created.length;
    if (saved) lines.push(`${saved} ${saved === 1 ? 'imagen subida' : 'imágenes subidas'}.`);
    if (result.existing) lines.push(`${result.existing} ${result.existing === 1 ? 'ya estaba' : 'ya estaban'} en la biblioteca.`);
    if (result.conflicts.length) lines.push(`Ya hay otra imagen con el mismo nombre, sin subir: ${result.conflicts.join(', ')}. Para reemplazarla, súbela desde el campo de imagen.`);
    for (const failure of result.failed) lines.push(`No se pudo subir ${failure.name}: ${failure.reason}`);
    return lines;
  });

  protected openUpload(): void {
    this.picked.set([]);
    this.addingImages.set(true);
  }

  protected onFiles(event: Event): void {
    const input = event.target as HTMLInputElement;
    this.picked.set(addFiles(this.picked(), Array.from(input.files ?? [])));
    input.value = '';
  }

  protected removePicked(file: File): void {
    this.picked.set(this.picked().filter((other) => other !== file));
  }

  /** Cierra el modal y sube: el avance y el resumen se ven en la página. */
  protected async uploadPicked(): Promise<void> {
    const files = [...this.picked()];
    if (!files.length || this.uploading()) return;
    this.addingImages.set(false);
    const bucket = this.bucket();
    const target = { folder: this.uploadFolder() };
    this.uploading.set(true);
    this.summary.set(null);
    this.progress.set({ done: 0, total: files.length, step: 0 });
    try {
      const result = await uploadImages(files, target, this.uploader, {
        signal: this.stop.signal,
        onProgress: (done, total) => this.progress.set({ done, total, step: 0 }),
        onPrepared: () => this.progress.update((current) => current && { ...current, step: 0.4 }),
      });
      this.progress.set({ done: files.length, total: files.length, step: 0 });
      this.summary.set(result);
      this.announceUpload(result);
      // Si mientras tanto se cambió de pestaña, la lista de ahora no es la de esta subida: no se recarga.
      if (result.created.length && this.bucket() === bucket) await this.grid().reload();
      if (result.created.length) await this.count();
    } finally {
      this.progress.set(null);
      this.uploading.set(false);
    }
  }

  private announceUpload(result: MediaBatchSummary): void {
    const detail = this.summaryLines().join(' ');
    if (result.failed.length && !result.created.length) this.alerts.showError('No se subieron las imágenes', detail);
    else if (result.failed.length || result.conflicts.length || result.existing) this.alerts.showWarning('Revisa la subida', detail);
    else if (result.created.length) this.alerts.showSuccess('Subida completa', detail);
  }

  protected onProductsSaved(): void {
    void this.grid().reload();
    void this.count();
  }

  protected select(id: string): void {
    // Las carpetas de un almacenamiento no existen en el otro.
    this.grid().folder.set(null);
    this.bucket.set(id === 'product-images' ? 'product-images' : 'site-images');
  }

  protected ask(asset: MediaAsset): void {
    this.error.set('');
    this.target.set(asset);
  }

  protected close(): void {
    if (this.deleting()) return;
    this.target.set(null);
  }

  protected async confirm(): Promise<void> {
    const asset = this.target();
    if (!asset || this.deleting()) return;
    this.deleting.set(true);
    this.error.set('');
    try {
      await this.library.remove(asset.id);
      this.grid().drop(asset.id);
      this.target.set(null);
      void this.count();
      this.alerts.showSuccess('Imagen borrada', 'Ya no está en la biblioteca.');
    } catch (failure) {
      this.error.set(
        failure instanceof MediaInUseError
          ? this.inUseMessage
          : 'No se pudo borrar la imagen. Inténtalo de nuevo.',
      );
      if (failure instanceof MediaInUseError) this.alerts.showWarning('La imagen está en uso', this.inUseMessage);
      else this.alerts.showError('No se borró la imagen', 'Inténtalo de nuevo.');
    } finally {
      this.deleting.set(false);
    }
  }
}
