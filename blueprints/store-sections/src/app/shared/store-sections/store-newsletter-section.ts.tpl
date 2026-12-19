import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';
import { FormControl, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';

import { sectionSize, type StoreSection } from '@core/store-design/store-design';
import { SaButton, SaInput } from '@shared/components';
import { settingParagraphs, settingText } from './section-content';

const BUTTON_SIZE_VALUES = ['xsmall', 'small', 'medium', 'high', 'large'] as const;
type NewsletterButtonSize = (typeof BUTTON_SIZE_VALUES)[number];

/** La invitación al boletín: título, texto, el campo del correo y el botón; el campo encima del botón en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-newsletter-section',
  imports: [ReactiveFormsModule, SaButton, SaInput],
  template: `
    <div class="store-newsletter">
      @if (text('heading')) {
        <h2 class="store-heading">{{ text('heading') }}</h2>
      }
      @for (paragraph of paragraphs(); track $index) {
        <p class="store-body">{{ paragraph }}</p>
      }
      <form class="store-newsletter-form" [formGroup]="form" (ngSubmit)="onSubmit()">
        <sa-input
          [inputId]="inputId()"
          formControlName="email"
          type="email"
          label="Correo electrónico"
          [placeholder]="text('placeholder')"
          autocomplete="email"
          variant="on"
        />
        <sa-button type="submit" [label]="text('buttonLabel')" [size]="buttonSize()" styleClass="store-button" />
      </form>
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
      width: min(100%, 36rem);
      align-items: center;
      gap: 0.5rem;
      margin-top: 0.5rem;
    }

    .store-newsletter-form sa-input {
      flex: 1;
      min-width: 0;
      --app-control-surface-bg: var(--store-card);
      --app-control-surface-border: var(--store-border);
      --app-control-surface-text: var(--store-text);
      --app-placeholder-color: var(--store-subtle);
      --app-control-focus-ring: color-mix(in srgb, var(--store-control-border) 60%, transparent);
    }

    .store-newsletter-form sa-button {
      display: flex;
      align-items: center;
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
  readonly subscribe = output<string>();

  private readonly email = new FormControl('', { nonNullable: true, validators: [Validators.email] });
  protected readonly form = new FormGroup({ email: this.email });

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected paragraphs(): string[] {
    return settingParagraphs(this.section(), 'body');
  }

  protected inputId(): string {
    return `store-newsletter-${this.section().id}-email`;
  }

  protected buttonSize(): NewsletterButtonSize {
    const size = sectionSize(this.section(), 'buttons');
    return size && BUTTON_SIZE_VALUES.includes(size as NewsletterButtonSize) ? (size as NewsletterButtonSize) : 'medium';
  }

  protected onSubmit(): void {
    if (!this.email.value.trim()) return;
    if (this.form.invalid) {
      this.email.markAsTouched();
      return;
    }
    this.subscribe.emit(this.email.value.trim());
  }
}
