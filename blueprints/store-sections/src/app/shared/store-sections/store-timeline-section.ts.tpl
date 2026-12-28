import { ChangeDetectionStrategy, Component, computed } from '@angular/core';

import { itemFramingKey } from '@shared/store-design/store-design';
import { SaTimeline, type SaTimelineItem } from '@shared/components';
import { settingItems, settingText } from './section-content';
import { StoreImageFraming } from './store-image-framing';
import { StoreFramedSection } from './store-framed-section';

/** Una línea de tiempo con los hitos de la marca, apilada o alternada, con los colores de la tienda. */
@Component({
  selector: '__PREFIX__-store-timeline-section',
  imports: [SaTimeline, StoreImageFraming],
  template: `
    @if (text('heading')) {
      <h2 class="store-title" [class.is-centered]="text('layout') === 'alternating'">
        {{ text('heading') }}
      </h2>
    }
    <sa-timeline
      class="store-timeline"
      [items]="milestones()"
      [layout]="text('layout') === 'alternating' ? 'alternating' : 'stacked'"
      [ariaLabel]="text('heading') || undefined"
      [imageTemplate]="imageTemplate"
    />
    <ng-template #imageTemplate let-item let-index="index">
      <img
        class="sa-timeline-image"
        saImageFraming
        [section]="section()"
        [image]="item.imageUrl || ''"
        [frameKey]="milestoneKey(index)"
        [preview]="preview()"
        [device]="device()"
        (framingChange)="framingChange.emit($event)"
        [src]="sized(item.imageUrl ?? '', 640)"
        [alt]="item.imageAlt ?? ''"
        loading="lazy"
      />
    </ng-template>
  `,
  styles: `
    .store-timeline {
      --sa-timeline-line: var(--store-border);
      --sa-timeline-dot: var(--store-primary);
      --sa-timeline-text: var(--store-text);
      --sa-timeline-muted: var(--store-muted);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreTimelineSection extends StoreFramedSection {
  /** La llave del encuadre del hito que va en esa posición. */
  protected milestoneKey(index: number): string {
    const item = settingItems(this.section(), 'items')[index];
    return item ? itemFramingKey('items', item, 'imageUrl') : '';
  }

  /** La misma lista mientras los hitos no cambian: la línea de tiempo compara por referencia. */
  protected readonly milestones = computed<SaTimelineItem[]>(() =>
    settingItems(this.section(), 'items').map((item) => ({
      label: item['label'],
      title: item['title'] ?? '',
      body: item['body'],
      imageUrl: item['imageUrl'],
    })),
  );

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
