import { ChangeDetectionStrategy, Component, computed, input, signal } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { SaIcon } from '@shared/components';
import { settingItems, settingText } from './section-content';
import { SaNativeButton } from '../components/sa-button/sa-native-button';

/** Preguntas que se abren para leer su respuesta, con el mismo acordeón del admin (`sa-collapse-grid`). La respuesta va en la página aunque esté cerrada. */
@Component({
  selector: '__PREFIX__-store-faq-section',
  imports: [SaNativeButton, SaIcon],
  template: `
    <div class="store-block">
      @if (heading()) {
        <h2 class="store-title is-centered">{{ heading() }}</h2>
      }
      <div class="store-faq">
        @for (item of questions(); track $index) {
          @let shown = open().has($index);
          <div class="store-question" [class.is-open]="shown">
            <h3>
              <button sa-button type="button" [id]="id($index) + '-title'" [attr.aria-expanded]="shown" [attr.aria-controls]="id($index)" (click)="toggle($index)">
                <span>{{ item['question'] }}</span>
                <sa-icon name="ChevronDown" size="16" />
              </button>
            </h3>
            <div class="sa-collapse-grid" role="region" [id]="id($index)" [attr.aria-labelledby]="id($index) + '-title'" [class.is-collapsed]="!shown" [attr.inert]="shown ? null : ''">
              <div><p class="store-body">{{ item['answer'] }}</p></div>
            </div>
          </div>
        }
      </div>
    </div>
  `,
  styles: `
    /* El título separado de las preguntas. */
    .store-block {
      display: flex;
      flex-direction: column;
      gap: 1.25rem;
    }

    .store-faq {
      display: flex;
      width: min(100%, 44rem);
      flex-direction: column;
      margin-inline: auto;
      border-top: 1px solid var(--store-border);
    }

    .store-question {
      border-bottom: 1px solid var(--store-border);
    }

    .store-question button {
      display: flex;
      width: 100%;
      text-align: left;
      cursor: pointer;
      align-items: center;
      justify-content: space-between;
      gap: 1rem;
      padding-block: 0.875rem;
      font-weight: 600;
    }

    .store-question button:focus-visible {
      outline: 2px solid var(--store-control-accent);
      outline-offset: 2px;
    }

    .store-question sa-icon {
      transition: rotate 320ms cubic-bezier(0.4, 0, 0.2, 1);
    }

    .store-question.is-open sa-icon {
      rotate: 180deg;
    }

    .store-question p {
      padding-bottom: 0.875rem;
      white-space: pre-line;
    }

    @media (prefers-reduced-motion: reduce) {
      .store-question sa-icon {
        transition: none;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFaqSection {
  readonly section = input.required<StoreSection>();
  protected readonly heading = computed(() => settingText(this.section(), 'heading'));
  protected readonly questions = computed(() => settingItems(this.section(), 'questions'));
  /** Las que están abiertas, por su lugar. */
  protected readonly open = signal<ReadonlySet<number>>(new Set());

  protected id(index: number): string {
    return `store-faq-${this.section().id}-${index}`;
  }

  protected toggle(index: number): void {
    this.open.update((current) => new Set(current.has(index) ? [...current].filter((other) => other !== index) : [...current, index]));
  }
}
