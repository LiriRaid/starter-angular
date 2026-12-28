import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { SaIcon } from '@shared/components';
import { settingItems, settingText } from './section-content';

/** Las razones para comprar, cada una en su tarjeta. */
@Component({
  selector: '__PREFIX__-store-benefits-section',
  imports: [SaIcon],
  template: `
    <div class="store-block">
      @if (heading()) {
        <h2 class="store-title is-centered">{{ heading() }}</h2>
      }
      <ul class="store-benefits">
        @for (benefit of benefits(); track $index) {
          <li class="store-benefit">
            <sa-icon name="CheckCircle" size="20" />
            <h3>{{ benefit['title'] }}</h3>
            <p class="store-body">{{ benefit['body'] }}</p>
          </li>
        }
      </ul>
    </div>
  `,
  styles: `
    /* El título separado de las tarjetas. */
    .store-block {
      display: flex;
      flex-direction: column;
      gap: 1.25rem;
    }

    .store-benefits {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(min(100%, 14rem), 1fr));
      gap: 0.75rem;
    }

    .store-benefit {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.375rem;
      padding: 1.25rem 1rem;
      border: 1px solid var(--store-border);
      border-radius: 0.75rem;
      text-align: center;
      background: var(--store-soft);
    }

    .store-benefit sa-icon {
      color: var(--store-chosen-primary, #16a34a);
    }

    .store-benefit h3 {
      font-weight: 700;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreBenefitsSection {
  readonly section = input.required<StoreSection>();
  protected readonly heading = computed(() => settingText(this.section(), 'heading'));
  protected readonly benefits = computed(() => settingItems(this.section(), 'benefits'));
}
