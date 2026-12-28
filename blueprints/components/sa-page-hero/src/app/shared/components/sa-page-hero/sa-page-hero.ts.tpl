import { ChangeDetectionStrategy, Component, ViewEncapsulation, input } from '@angular/core';

/** La cabecera de una pantalla de administración: de qué sección es, su título y su acción; debajo, sus indicadores. */
@Component({
  selector: 'sa-page-hero',
  template: `
    <header class="admin-hero flex min-w-0 flex-col gap-5 p-4 md:p-5">
      <div class="admin-hero__content flex min-w-0 flex-wrap items-start justify-between gap-4">
        <!-- Con un ancho de partida, en pantallas angostas la acción baja a su línea en vez de aplastar el título. -->
        <div class="flex min-w-0 flex-1 basis-64 flex-col gap-2">
          <span class="admin-eyebrow text-caption-2-bold">{{ eyebrow() }}</span>
          <div class="flex min-w-0 flex-col gap-1">
            <h1 class="text-body-1-bold text-(--app-text-color)">{{ heading() }}</h1>
            <p class="text-caption-1-regular text-(--app-text-muted)">{{ description() }}</p>
          </div>
        </div>
        <ng-content select="[hero-actions]" />
      </div>
      <div class="admin-hero__content">
        <ng-content />
      </div>
    </header>
  `,
  styleUrl: './sa-page-hero.css',
  // Sus clases las usa también la pantalla (la barra de filtros): el estilo no se encierra en el componente.
  encapsulation: ViewEncapsulation.None,
  host: { class: 'block min-w-0' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaPageHero {
  readonly eyebrow = input.required<string>();
  readonly heading = input.required<string>();
  readonly description = input('');
}
