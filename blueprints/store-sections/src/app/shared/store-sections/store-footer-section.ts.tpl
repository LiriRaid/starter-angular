import { ChangeDetectionStrategy, Component, computed, input, output, inject } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import { settingItems, settingText } from './section-content';
import { StoreNewsletterSection } from './store-newsletter-section';
import { STORE_IMAGE } from './store-image';

/** El icono de trazo de cada red (Lucide no trae marcas). */
const NETWORKS = [
  { id: 'instagram', label: 'Instagram', path: 'M7 2h10a5 5 0 0 1 5 5v10a5 5 0 0 1-5 5H7a5 5 0 0 1-5-5V7a5 5 0 0 1 5-5Zm9 9.4a4 4 0 1 1-7.9 1.2 4 4 0 0 1 7.9-1.2ZM17.5 6.5h.01' },
  { id: 'facebook', label: 'Facebook', path: 'M18 2h-3a5 5 0 0 0-5 5v3H7v4h3v8h4v-8h3l1-4h-4V7a1 1 0 0 1 1-1h3Z' },
  { id: 'tiktok', label: 'TikTok', path: 'M9 12a4 4 0 1 0 4 4V3a5 5 0 0 0 5 5' },
  { id: 'whatsapp', label: 'WhatsApp', path: 'M3 21l1.65-4.8a9 9 0 1 1 3.4 3.3L3 21Zm6-12.5c0 3.6 2.9 6.5 6.5 6.5l1-1.6-2.3-1-1 1a5 5 0 0 1-2.6-2.6l1-1-1-2.3-1.6 1Z' },
  { id: 'youtube', label: 'YouTube', path: 'M2.5 7.5A2.5 2.5 0 0 1 5 5h14a2.5 2.5 0 0 1 2.5 2.5v9A2.5 2.5 0 0 1 19 19H5a2.5 2.5 0 0 1-2.5-2.5Zm7.5 1.5 5 3-5 3Z' },
  { id: 'x', label: 'X', path: 'M4 4h4l12 16h-4ZM4 20l6.5-7M20 4l-6.5 7' },
  { id: 'telegram', label: 'Telegram', path: 'M21 4 3 11l6 2 2 6 3-4 5 4ZM9 13l8-6' },
] as const;

/** Las tres columnas de enlaces, con el ajuste de su título y el de su lista. */
const COLUMNS = [
  { title: 'infoTitle', links: 'infoLinks' },
  { title: 'aboutTitle', links: 'aboutLinks' },
  { title: 'policyTitle', links: 'policyLinks' },
] as const;

/**
 * El pie de la tienda, en todas las páginas: el boletín junto a tres columnas de enlaces; debajo, la marca centrada y las
 * redes; al final, la línea de derechos reservados. Un enlace sin dirección sale como texto. «Síguenos» sale solo si está
 * encendido y tiene redes; una sin dirección sale como icono sin enlace.
 */
@Component({
  selector: '__PREFIX__-store-footer-section',
  imports: [StoreNewsletterSection],
  template: `
    <footer class="store-footer">
      <div class="store-footer-row store-footer-top">
        @if (section().settings['showNewsletter'] === true) {
          <div class="store-footer-newsletter">
            <__PREFIX__-store-newsletter-section [section]="section()" (subscribe)="subscribe.emit($event)" />
          </div>
        }
        <div class="store-footer-links">
          @for (column of columns(); track column.title) {
            <nav class="store-footer-column" [attr.aria-label]="column.title">
              <h3>{{ column.title }}</h3>
              <ul>
                @for (link of column.links; track $index) {
                  <li>
                    @if (link['href']) {
                      <a [href]="link['href']">{{ link['label'] }}</a>
                    } @else {
                      <span>{{ link['label'] }}</span>
                    }
                  </li>
                }
              </ul>
            </nav>
          }
        </div>
      </div>
      <div class="store-footer-row store-footer-middle">
        <div class="store-footer-about">
          <p class="store-footer-brand">
            @if (text('logoUrl')) {
              <img loading="lazy" [src]="sized(text('logoUrl'), 128)" alt="" />
            }
            <span>{{ text('brand') }}</span>
          </p>
          @if (text('tagline')) {
            <p class="store-body">{{ text('tagline') }}</p>
          }
        </div>
        @if (social().length) {
        <div class="store-footer-follow">
          <h3>Síguenos</h3>
          <ul class="store-footer-social">
            @for (network of social(); track $index) {
              <li>
                @if (network.href) {
                  <a [href]="network.href" [attr.aria-label]="network.label" target="_blank" rel="noopener noreferrer">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path [attr.d]="network.path" /></svg>
                  </a>
                } @else {
                  <span role="img" [attr.aria-label]="network.label">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path [attr.d]="network.path" /></svg>
                  </span>
                }
              </li>
            }
          </ul>
        </div>
        }
      </div>
      <p class="store-footer-legal">© {{ year }} {{ text('brand').toUpperCase() }}. {{ text('legal') }}</p>
    </footer>
  `,
  styles: `
    .store-footer {
      display: flex;
      flex-direction: column;
      gap: 1.25rem;
      border-top: 1px solid var(--store-border);
      padding: 1.75rem var(--store-edge) 1rem;
      font-size: var(--store-text-size, var(--font-size-caption-1));
    }

    .store-footer-row {
      display: grid;
      grid-template-columns: repeat(2, minmax(0, 1fr));
      gap: 1.25rem 2rem;
    }

    .store-footer-middle,
    .store-footer-legal {
      border-top: 1px solid var(--store-border);
      padding-top: 1.25rem;
    }

    .store-footer h3 {
      font-size: var(--font-size-caption-2);
      font-weight: 700;
      letter-spacing: 0.12em;
      text-transform: uppercase;
    }

    .store-footer-links {
      display: grid;
      grid-template-columns: repeat(3, minmax(0, 1fr));
      align-content: start;
      gap: 1rem;
    }

    .store-footer-links:only-child {
      grid-column: 1 / -1;
    }

    .store-footer-column,
    .store-footer-column ul,
    .store-footer-follow {
      display: flex;
      flex-direction: column;
      align-items: flex-start;
      gap: 0.5rem;
    }

    .store-footer-column :is(a, span) {
      color: var(--store-muted);
    }

    .store-footer-column a:hover {
      text-decoration: underline;
      color: var(--store-text);
    }

    .store-footer-middle {
      align-items: center;
    }

    .store-footer-about {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.375rem;
      text-align: center;
    }

    .store-footer-brand {
      display: flex;
      align-items: center;
      gap: 0.5rem;
      font-size: var(--store-brand-size, var(--font-size-subtitle-3));
      font-weight: 700;
    }

    /* La misma letra que el nombre del header. */
    .store-footer-brand span {
      font-family: var(--store-brand-font, inherit);
      font-synthesis-weight: none;
    }

    .store-footer-brand img {
      width: auto;
      height: var(--store-logo-height, 3.5rem);
    }

    .store-footer-social {
      display: flex;
      gap: 0.5rem;
    }

    .store-footer-social :is(a, span) {
      display: flex;
      width: 2rem;
      height: 2rem;
      align-items: center;
      justify-content: center;
      border-radius: 999px;
    }

    .store-footer-social a:hover {
      background: color-mix(in srgb, var(--store-text) 10%, transparent);
    }

    .store-footer-social svg {
      width: 1.25rem;
      height: 1.25rem;
    }

    .store-footer-legal {
      font-size: var(--font-size-caption-2);
      color: var(--store-subtle);
    }

    @container store-section (width < 36rem) {
      .store-footer-row {
        grid-template-columns: minmax(0, 1fr);
      }

      /* Las tres columnas en una fila, centradas, separadas del boletín. */
      .store-footer-links {
        gap: 0.5rem;
        text-align: center;
      }

      .store-footer-newsletter + .store-footer-links {
        border-top: 1px solid var(--store-border);
        padding-top: 1.25rem;
      }

      .store-footer-column,
      .store-footer-column ul,
      .store-footer-follow {
        align-items: center;
      }

      .store-footer h3 {
        letter-spacing: 0.04em;
      }

      .store-footer-legal {
        text-align: center;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreFooterSection {
  protected readonly sized = inject(STORE_IMAGE);
  readonly section = input.required<StoreSection>();
  readonly subscribe = output<string>();
  protected readonly year = new Date().getFullYear();

  protected readonly social = computed(() => {
    if (this.section().settings['showSocial'] !== true) return [];
    return settingItems(this.section(), 'socialLinks').flatMap((item) => {
      const network = NETWORKS.find((entry) => entry.id === item['network']);
      return network ? [{ ...network, href: item['href'] }] : [];
    });
  });
  protected readonly columns = computed(() =>
    COLUMNS.map((column) => ({ title: this.text(column.title), links: settingItems(this.section(), column.links) })).filter((column) => column.links.length),
  );

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
