import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingParagraphs, settingText } from './section-content';

/** Un bloque de texto: antetítulo, título, párrafos y un botón, alineado a un lado o al centro. */
@Component({
  selector: '__PREFIX__-store-text-section',
  imports: [SaButton],
  template: `
    <div class="store-text" [class.is-centered]="text('alignment') === 'center'" [class.is-right]="text('alignment') === 'right'">
      @if (text('eyebrow')) {
        <p class="store-eyebrow">{{ text('eyebrow') }}</p>
      }
      @if (text('heading')) {
        <h2 class="store-heading">{{ text('heading') }}</h2>
      }
      @for (paragraph of paragraphs('body'); track $index) {
        <p class="store-body">{{ paragraph }}</p>
      }
      @if (text('buttonLabel') && text('buttonHref')) {
        <sa-button styleClass="store-button" [href]="text('buttonHref')" [label]="text('buttonLabel')" />
      }
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreTextSection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(key: string): string[] {
    return settingParagraphs(this.section(), key);
  }
}
