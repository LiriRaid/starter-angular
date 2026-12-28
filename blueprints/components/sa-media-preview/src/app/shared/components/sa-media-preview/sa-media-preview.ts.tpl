import {
  ChangeDetectionStrategy,
  Component,
  ViewEncapsulation,
  computed,
  inject,
  input,
  linkedSignal,
  model,
} from '@angular/core';
import { DomSanitizer, type SafeResourceUrl } from '@angular/platform-browser';

import { SaButton } from '../sa-button/sa-button';
import { SaModal } from '../sa-modal/sa-modal';
import { downloadFile } from '@shared/utils/download-file';

export type MediaPreviewKind = 'image' | 'pdf';

const HTTP_URL = /^https?:\/\//i;

/** Modal de zoom (imagen) / preview inline (PDF) de un adjunto del chat — construido sobre
 *  sa-modal en variant="preview" (ya trae su propio botón de cerrar flotante, así
 *  que acá solo se agrega el botón de descarga cuando aplica). */
@Component({
  selector: 'sa-media-preview',
  standalone: true,
  imports: [SaModal, SaButton],
  templateUrl: './sa-media-preview.html',
  styleUrl: './sa-media-preview.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaMediaPreview {
  private readonly sanitizer = inject(DomSanitizer);

  readonly visible = model<boolean>(false);
  readonly kind = input<MediaPreviewKind>('image');
  readonly url = input<string>('');
  readonly fileName = input<string | null>(null);

  /** Solo `http(s)` llega al visor: cualquier otro esquema (`javascript:`, `data:`) queda en blanco. */
  readonly safeUrl = computed<SafeResourceUrl>(() =>
    this.sanitizer.bypassSecurityTrustResourceUrl(
      HTTP_URL.test(this.url()) ? this.url() : 'about:blank',
    ),
  );

  /** El archivo puede vivir en otro origen (tu almacenamiento), y ahí `download` en un `<a>` normal es
   *  ignorado por el navegador y termina navegando al archivo en vez de bajarlo — se trae
   *  como blob primero para forzar la descarga real. */
  async download(): Promise<void> {
    try {
      const response = await fetch(this.url());
      const blob = await response.blob();
      downloadFile(blob, blob.type, this.fileName() || this.fileNameFromUrl());
    } catch {
      // Mismo criterio que el visor: solo `http(s)` se abre; `javascript:` o `data:` no salen en una ventana nueva.
      if (HTTP_URL.test(this.url())) window.open(this.url(), '_blank');
    }
  }

  /** La imagen que se ve. Al cerrar, quien la usa la quita: se conserva mientras el panel se desvanece. */
  protected readonly shown = linkedSignal<string, string>({ source: () => this.url(), computation: (url, previous) => url || previous?.value || '' });
  /** Ancho entre alto, para darle al panel su forma; `null` mientras no llega. */
  protected readonly ratio = linkedSignal<string, number | null>({ source: () => this.shown(), computation: () => null });

  protected measure(event: Event): void {
    const { naturalWidth, naturalHeight } = event.target as HTMLImageElement;
    if (naturalWidth && naturalHeight) this.ratio.set(naturalWidth / naturalHeight);
  }

  close(): void {
    this.visible.set(false);
  }

  /** WhatsApp no manda nombre original para imágenes/stickers — el archivo real (binario,
   *  nunca base64) igual queda guardado en el bucket con su propio nombre, así que se usa ese
   *  en vez de un genérico "archivo". */
  private fileNameFromUrl(): string {
    try {
      const path = new URL(this.url()).pathname;
      return decodeURIComponent(path.substring(path.lastIndexOf('/') + 1)) || 'archivo';
    } catch {
      return 'archivo';
    }
  }
}
