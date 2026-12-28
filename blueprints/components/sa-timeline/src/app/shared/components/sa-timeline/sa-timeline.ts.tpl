import { NgTemplateOutlet } from '@angular/common';
import {
  ChangeDetectionStrategy,
  Component,
  TemplateRef,
  ViewEncapsulation,
  input,
} from '@angular/core';

export type SaTimelineLayout = 'stacked' | 'alternating';

/** Un hito: su título y, si los tiene, una etiqueta (un año, una fecha), un texto y una imagen. */
export interface SaTimelineItem {
  readonly title: string;
  readonly label?: string;
  readonly body?: string;
  readonly imageUrl?: string;
  readonly imageAlt?: string;
}

/**
 * Una línea de tiempo: hitos en orden sobre una línea con un punto por hito. `stacked` los pone en una columna, con la
 * línea a la izquierda; `alternating` los reparte a los dos lados de una línea central y, en un contenedor estrecho
 * (menos de 36rem), vuelve a la columna. Los colores salen de los tokens de la aplicación y se cambian con
 * `--sa-timeline-line`, `--sa-timeline-dot`, `--sa-timeline-text` y `--sa-timeline-muted` (una tienda con su propio
 * aspecto los fija en el contenedor).
 */
@Component({
  selector: 'sa-timeline',
  standalone: true,
  imports: [NgTemplateOutlet],
  templateUrl: './sa-timeline.html',
  styleUrl: './sa-timeline.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
  encapsulation: ViewEncapsulation.None,
  host: { class: 'sa-timeline-host' },
})
export class SaTimeline {
  readonly items = input<readonly SaTimelineItem[]>([]);
  readonly layout = input<SaTimelineLayout>('stacked');
  readonly ariaLabel = input<string | undefined>(undefined);
  /** Plantilla opcional para personalizar la imagen de cada hito. */
  readonly imageTemplate = input<TemplateRef<{ $implicit: SaTimelineItem; index: number }> | null>(
    null,
  );
}
