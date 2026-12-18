import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { settingParagraphs, settingText } from './section-content';

/** La invitación al boletín: título, texto, el campo del correo y el botón; el campo encima del botón en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-newsletter-section',
  template: `
    <div class="store-newsletter">
      @if (text('heading')) {
        <h2 class="store-heading">{{ text('heading') }}</h2>
      }
      @for (paragraph of paragraphs(); track $index) {
        <p class="store-body">{{ paragraph }}</p>
      }
      <div class="store-newsletter-form">
        <span class="store-newsletter-field">{{ text('placeholder') }}</span>
        <span class="store-button">{{ text('buttonLabel') }}</span>
      </div>
    </div>
  `,
  styles: `
    .store-newsletter {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.75rem;
      padding: 2.5rem 1.5rem;
      border-radius: 1rem;
      text-align: center;
      background: var(--store-soft);
    }

    .store-newsletter-form {
      display: flex;
      width: min(100%, 28rem);
      align-items: center;
      gap: 0.5rem;
      margin-top: 0.5rem;
    }

    .store-newsletter-field {
      flex: 1;
      border: 1px solid var(--store-border);
      border-radius: 999px;
      padding: 0.625rem 1rem;
      text-align: left;
      color: var(--store-subtle);
      background: var(--store-card);
    }

    .store-newsletter-form .store-button {
      margin-top: 0;
      text-align: center;
    }

    @container store-section (width < 36rem) {
      .store-newsletter-form {
        flex-direction: column;
        align-items: stretch;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreNewsletterSection {
  readonly section = input.required<StoreSection>();

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }
}
