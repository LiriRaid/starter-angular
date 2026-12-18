import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { SaTimeline, type SaTimelineItem } from '@shared/components';
import { settingItems, settingText } from './section-content';

/** Una línea de tiempo con los hitos de la marca, apilada o alternada, con los colores de la tienda. */
@Component({
  selector: '__PREFIX__-store-timeline-section',
  imports: [SaTimeline],
  template: `
    @if (text('heading')) {
      <h2 class="store-title" [class.is-centered]="text('layout') === 'alternating'">{{ text('heading') }}</h2>
    }
    <sa-timeline class="store-timeline" [items]="milestones()" [layout]="text('layout') === 'alternating' ? 'alternating' : 'stacked'" [ariaLabel]="text('heading') || undefined" />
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
export class StoreTimelineSection {
  readonly section = input.required<StoreSection>();

  /** La misma lista mientras los hitos no cambian: la línea de tiempo compara por referencia. */
  protected readonly milestones = computed<SaTimelineItem[]>(() =>
    settingItems(this.section(), 'items').map((item) => ({ label: item['label'], title: item['title'] ?? '', body: item['body'], imageUrl: item['imageUrl'] })),
  );

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
