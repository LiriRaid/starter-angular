import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

/** El avance de una subida: cuántos van y el porcentaje, contando también la parte hecha del que está en curso. */
@Component({
  selector: '__PREFIX__-upload-progress',
  template: `
    <div class="flex flex-col gap-1.5">
      <div class="flex items-center justify-between gap-2 text-caption-1-regular text-(--app-text-subtle)">
        <span role="status">Subiendo {{ done() }} de {{ total() }}…</span>
        <span class="text-caption-1-bold text-(--app-text-color)" data-percent>{{ percent() }}%</span>
      </div>
      <div class="h-2 overflow-hidden rounded-full bg-(--app-panel-muted-bg)" role="progressbar" aria-label="Avance de la subida" [attr.aria-valuenow]="percent()" aria-valuemin="0" aria-valuemax="100">
        <div class="h-full rounded-full bg-(--sa-primary-color) transition-[width] duration-300 motion-reduce:transition-none" [style.width.%]="percent()"></div>
      </div>
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class UploadProgress {
  readonly done = input.required<number>();
  readonly total = input.required<number>();
  /** Cuánto va del archivo en curso, de 0 a 1. */
  readonly step = input(0);

  protected readonly percent = computed(() => (this.total() ? Math.round((Math.min(this.total(), this.done() + this.step()) / this.total()) * 100) : 0));
}
