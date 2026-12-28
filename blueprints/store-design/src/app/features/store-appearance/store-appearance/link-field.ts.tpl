import { ChangeDetectionStrategy, Component, computed, effect, inject, input, output, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { StoreDesignService } from '@shared/store-design/store-design.service';
import { SaInput, SaSelect } from '@shared/components';

const NONE = '__none';
const OTHER = '__other';

/**
 * Un enlace de una sección: se elige entre las páginas de la tienda, con su ruta real (`/store`, `/new-arrivals`), o «Sin enlace»
 * u «Otra dirección» para una externa. Así un botón nunca apunta a una ruta que no existe; la dirección escrita a mano
 * (`https://…`, `#ancla`, `mailto:`) solo aparece cuando se pide o cuando el enlace guardado no es una página.
 */
@Component({
  selector: '__PREFIX__-link-field',
  imports: [FormsModule, SaInput, SaSelect],
  templateUrl: './link-field.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class LinkField {
  private readonly design = inject(StoreDesignService);

  readonly inputId = input.required<string>();
  readonly label = input.required<string>();
  readonly value = input('');
  readonly hint = input<string | undefined>(undefined);

  readonly valueChange = output<string>();

  /** Se eligió «Otra dirección»: el campo se queda abierto aunque aún no haya nada escrito. */
  private readonly asked = signal(false);

  protected readonly options = computed(() => [
    { label: 'Sin enlace', value: NONE },
    ...this.design.pages().map((page) => ({ label: page.name, value: `/${page.slug}` })),
    { label: 'Otra dirección', value: OTHER },
  ]);

  private readonly isPage = computed(() => this.design.pages().some((page) => `/${page.slug}` === this.value()));
  protected readonly custom = computed(() => this.asked() || (this.value() !== '' && !this.isPage()));
  protected readonly selected = computed(() => (this.custom() ? OTHER : this.value() === '' ? NONE : this.value()));

  constructor() {
    // Si el enlace pasa a ser una página desde fuera (deshacer, otra tarjeta), el campo de la dirección se cierra.
    effect(() => {
      if (this.isPage()) untracked(() => this.asked.set(false));
    });
  }

  protected choose(value: string): void {
    if (value === OTHER) {
      this.asked.set(true);
      // Sobre una página, la dirección empieza vacía: así lo guardado cambia con lo que se escribe.
      if (this.isPage()) this.valueChange.emit('');
      return;
    }
    this.asked.set(false);
    this.valueChange.emit(value === NONE ? '' : value);
  }

  protected write(value: string): void {
    this.valueChange.emit(value);
  }
}
