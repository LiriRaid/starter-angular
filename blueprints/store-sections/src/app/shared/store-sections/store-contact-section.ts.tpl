import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { SaIcon } from '@shared/components';
import { settingParagraphs, settingText } from './section-content';

interface ContactLine {
  readonly icon: string;
  readonly label: string;
  readonly text: string;
  readonly href?: string;
}

/** Cómo encontrar la tienda: solo sale lo que tiene algo escrito. */
@Component({
  selector: '__PREFIX__-store-contact-section',
  imports: [SaIcon],
  template: `
    <div class="store-contact">
      @if (text('heading')) {
        <h2 class="store-title is-centered">{{ text('heading') }}</h2>
      }
      @for (paragraph of paragraphs(); track $index) {
        <p class="store-body">{{ paragraph }}</p>
      }
      @if (lines().length) {
        <ul class="store-contact-lines">
          @for (line of lines(); track line.label) {
            <li>
              <sa-icon [name]="line.icon" size="18" />
              <span class="sr-only">{{ line.label }}:</span>
              @if (line.href) {
                <a class="store-link" [href]="line.href">{{ line.text }}</a>
              } @else {
                <span>{{ line.text }}</span>
              }
            </li>
          }
        </ul>
      }
    </div>
  `,
  styles: `
    .store-contact {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.75rem;
      text-align: center;
    }

    .store-contact-lines {
      display: flex;
      flex-wrap: wrap;
      justify-content: center;
      gap: 0.75rem 1.5rem;
    }

    .store-contact-lines li {
      display: flex;
      align-items: center;
      gap: 0.5rem;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreContactSection {
  readonly section = input.required<StoreSection>();

  protected readonly lines = computed<readonly ContactLine[]>(() => {
    const whatsapp = this.text('whatsapp');
    const phone = this.text('phone');
    const email = this.text('email');
    return [
      { icon: 'MessageCircle', label: 'WhatsApp', text: whatsapp && 'Escríbenos por WhatsApp', href: whatsapp },
      { icon: 'Phone', label: 'Teléfono', text: phone, href: /\d/.test(phone) ? `tel:${phone.replace(/[^+\d]/g, '')}` : '' },
      { icon: 'Mail', label: 'Correo', text: email, href: `mailto:${email}` },
      { icon: 'Home', label: 'Dirección', text: this.text('address') },
      { icon: 'Clock', label: 'Horario', text: this.text('hours') },
    ].filter((line) => line.text);
  });

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }
}
