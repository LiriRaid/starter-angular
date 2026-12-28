import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { SaButton } from '@shared/components';
import { settingParagraphs, settingText } from './section-content';

/** Un bloque de texto: antetítulo, título, párrafos y un botón, alineado a un lado o al centro. */
@Component({
  selector: '__PREFIX__-store-text-section',
  imports: [SaButton],
  template: `
    <div
      class="store-text"
      [class.is-centered]="text('alignment') === 'center'"
      [class.is-right]="text('alignment') === 'right'"
      [class.is-column]="text('alignment') === 'column'"
    >
      @if (text('eyebrow')) {
        <p class="store-eyebrow">{{ text('eyebrow') }}</p>
      }
      @if (text('heading')) {
        <h2 class="store-heading text-caption-2-regular">{{ text('heading') }}</h2>
      }
      @for (paragraph of paragraphs('body'); track $index) {
        @if (isSubheading(paragraph)) {
          <h3 class="store-subheading">{{ paragraph }}</h3>
        } @else {
          <p class="store-body">{{ paragraph }}</p>
        }
      }
      @if (text('buttonLabel') && text('buttonHref')) {
        <sa-button
          styleClass="store-button"
          [href]="text('buttonHref')"
          [label]="text('buttonLabel')"
        />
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

  /** Una línea escrita toda en mayúsculas separa un apartado. */
  protected isSubheading(line: string): boolean {
    return line === line.toUpperCase() && line !== line.toLowerCase();
  }

  protected paragraphs(key: string): string[] {
    return settingParagraphs(this.section(), key);
  }
}
