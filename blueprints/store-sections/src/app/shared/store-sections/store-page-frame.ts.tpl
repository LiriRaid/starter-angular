import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import type { StoreSection } from '@shared/store-design/store-design';
import type { StoreLook, StoreMode } from '@shared/store-design/store-theme';
import { StoreSections } from './store-sections';
import { brandFontOf } from './store-brand-font';

/**
 * El header y el footer publicados alrededor de una página que no sale del diseño (la cuenta y el pedido), con su contenido
 * centrado entre los dos. Lo usan la tienda y la vista previa del backoffice, así que se ven igual.
 */
@Component({
  selector: '__PREFIX__-store-page-frame',
  imports: [StoreSections],
  template: `
    <__PREFIX__-store-sections [sections]="header()" [look]="look()" [preview]="preview()" [previewPath]="previewPath()" [previewDevice]="previewDevice()" (previewNavigate)="previewNavigate.emit($event)" (modeChange)="modeChange.emit($event)" />
    <div class="store-page-body" [attr.data-wide]="wide() ? '' : null" [attr.data-fit]="fit() ? '' : null" [attr.data-centered]="centered() ? '' : null">
      <ng-content />
    </div>
    <__PREFIX__-store-sections [sections]="footer()" [look]="look()" [preview]="preview()" [previewDevice]="previewDevice()" (previewNavigate)="previewNavigate.emit($event)" />
  `,
  styles: `
    :host {
      display: flex;
      flex-direction: column;
      gap: 1.25rem;
      color: var(--store-text);
      background: var(--store-bg);
    }

    /* La lista de secciones crece sola para llenar la página; aquí hay dos (header y footer) y quien crece es el centro. */
    :host > __PREFIX__-store-sections {
      flex: none;
    }

    /* El header se queda arriba: se pega su caja, porque dentro de ella, que mide lo mismo, no tiene dónde quedarse. */
    :host > __PREFIX__-store-sections:first-child {
      position: sticky;
      top: 0;
      z-index: 60;
      /* El aire de debajo va por fuera de la caja: pegada, no tapa nada. */
      margin-bottom: 1.5rem;
    }

    /* Sin relleno ni fondo propios: lo que pasa por detrás de la píldora se ve, como en las páginas del diseño. */
    :host > __PREFIX__-store-sections:first-child ::ng-deep .store-page {
      padding-bottom: 0;
      background: transparent;
    }

    @media (width < 36rem) {
      :host > __PREFIX__-store-sections:first-child {
        margin-bottom: 1rem;
      }
    }

    .store-page-body {
      display: flex;
      width: min(100% - 2rem, 40rem);
      flex: 1 0 auto;
      flex-direction: column;
      justify-content: center;
      gap: 1.5rem;
      margin-inline: auto;
      padding-block: 2rem;
    }

    /* La ficha de un producto usa todo el ancho y empieza arriba. */
    .store-page-body[data-wide] {
      width: 100%;
      justify-content: flex-start;
      margin-top: -0.5rem;
      padding-block: 0 2rem;
      /* Nunca mide menos que la pantalla: mientras carga, el footer queda debajo y no salta. */
      min-height: 100dvh;
    }

    /* La cuenta y el pedido empiezan arriba y no fuerzan el alto: el footer queda al pie de la pantalla. */
    .store-page-body[data-fit] {
      min-height: 0;
      justify-content: flex-start;
      margin-top: -0.5rem;
      padding-block: 1rem 2rem;
    }

    /* Entrar: poco y fijo, así que va en el centro de lo que queda entre el header y el footer, algo más ancho. */
    .store-page-body[data-centered] {
      width: min(100% - 2rem, 46rem);
      justify-content: center;
      margin-top: 0;
      /* Lo de abajo compensa el margen del header, para que quede el mismo aire a los dos lados. */
      padding-block: 0 1.5rem;
    }

    @media (width < 36rem) {
      .store-page-body[data-centered] {
        padding-bottom: 1rem;
      }
    }
  `,
  // El pie se dibuja aparte del header: la letra del nombre la hereda de aquí.
  host: { '[style.--store-brand-font]': 'brandFont()' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StorePageFrame {
  /** Las secciones de la portada; de aquí solo salen el header y el footer. */
  readonly sections = input.required<readonly StoreSection[]>();
  readonly look = input.required<StoreLook>();
  readonly preview = input(false);
  readonly wide = input(false);
  /** El contenido empieza arriba, sin un alto mínimo propio. */
  readonly fit = input(false);
  /** El contenido va en el centro y algo más ancho: solo para lo corto que no cambia de alto al cargar. */
  readonly centered = input(false);
  readonly previewDevice = input<'desktop' | 'mobile'>('desktop');
  readonly previewPath = input('/home');
  readonly previewNavigate = output<string>();
  readonly modeChange = output<StoreMode>();

  protected readonly header = computed(() => this.sections().filter((section) => section.type === 'header'));
  protected readonly brandFont = computed(() => brandFontOf(this.sections()));
  protected readonly footer = computed(() => this.sections().filter((section) => section.type === 'footer'));
}
