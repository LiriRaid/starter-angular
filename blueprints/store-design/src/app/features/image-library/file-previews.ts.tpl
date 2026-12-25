import { NgTemplateOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, TemplateRef, booleanAttribute, contentChild, effect, inject, input, output, signal } from '@angular/core';

import { SaButton } from '@shared/components';

interface Preview {
  readonly file: File;
  readonly url: string;
}

/** La misma foto elegida dos veces: su nombre, su peso y su fecha. */
const same = (a: File, b: File): boolean => a.name === b.name && a.size === b.size && a.lastModified === b.lastModified;

/** Lo que ya estaba elegido más lo que se elige ahora, sin repetir. */
export const addFiles = (chosen: readonly File[], added: readonly File[]): readonly File[] => [...chosen, ...added.filter((file) => !chosen.some((other) => same(other, file)))];

/**
 * Las fotos elegidas, antes de subirlas, cada una con su botón para quitarla. Con una plantilla dentro, cada foto lleva al
 * lado los campos que dibuje. Sus direcciones temporales se sueltan al quitarlas y al cerrar.
 */
@Component({
  selector: '__PREFIX__-file-previews',
  imports: [NgTemplateOutlet, SaButton],
  template: `
    @if (previews().length) {
      <ul [class]="detail() ? 'flex flex-col gap-3' : 'grid max-h-56 grid-cols-[repeat(auto-fill,minmax(5rem,1fr))] gap-2 overflow-y-auto'" aria-label="Vista previa de las fotos elegidas">
        @for (preview of previews(); track preview.file; let index = $index) {
          <li [class]="detail() ? 'flex min-w-0 flex-col gap-3 rounded-xl border border-(--app-border-color) p-3 sm:flex-row' : 'flex min-w-0 flex-col gap-1'" data-preview>
            <div [class]="detail() ? 'flex w-24 shrink-0 flex-col gap-1' : 'flex min-w-0 flex-col gap-1'">
              <div class="relative">
                @if (preview.url) {
                  <img class="aspect-square w-full rounded-lg border border-(--app-border-color) bg-(--app-surface-bg) object-contain" [src]="preview.url" [alt]="preview.file.name" loading="lazy" decoding="async" />
                } @else {
                  <span class="block aspect-square w-full rounded-lg border border-(--app-border-color) bg-(--app-surface-bg)"></span>
                }
                @if (removable()) {
                  <span class="absolute top-1 right-1 flex">
                    <sa-button size="xsmall" variant="text" icon="X" iconSize="14" styleClass="sa-icon-overlay-btn" [ariaLabel]="'Quitar ' + preview.file.name" (onClick)="removed.emit(preview.file)" />
                  </span>
                }
              </div>
              <span class="truncate text-caption-2-regular text-(--app-text-subtle)">{{ preview.file.name }}</span>
            </div>
            @if (detail(); as template) {
              <div class="min-w-0 flex-1">
                <ng-container *ngTemplateOutlet="template; context: { $implicit: preview.file, index: index }" />
              </div>
            }
          </li>
        }
      </ul>
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class FilePreviews {
  readonly files = input<readonly File[]>([]);
  readonly removable = input(false, { transform: booleanAttribute });
  readonly removed = output<File>();
  /** Los campos de cada foto, si quien la usa los pone. */
  protected readonly detail = contentChild(TemplateRef);
  protected readonly previews = signal<readonly Preview[]>([]);
  private readonly urls = new Map<File, string>();

  constructor() {
    effect(() => {
      const files = this.files();
      for (const [file, url] of this.urls) {
        if (files.includes(file)) continue;
        URL.revokeObjectURL(url);
        this.urls.delete(file);
      }
      this.previews.set(
        files.map((file) => {
          // Sin dirección temporal no hay miniatura; la foto sigue en la lista, con sus campos y su botón.
          try {
            const url = this.urls.get(file) ?? URL.createObjectURL(file);
            this.urls.set(file, url);
            return { file, url };
          } catch {
            return { file, url: '' };
          }
        }),
      );
    });
    inject(DestroyRef).onDestroy(() => this.urls.forEach((url) => URL.revokeObjectURL(url)));
  }
}
