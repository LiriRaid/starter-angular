import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import { MIN_INTENSITY } from '@shared/store-design/store-theme';

/**
 * Cuánto se ve un color, de `MIN_INTENSITY` a 100 %: una barra con una bola que se arrastra de forma continua (de 1 en 1 %, o con
 * las flechas), coloreada solo hasta donde está la bola. Dice su valor a la derecha y, para un lector de pantalla, con su nombre.
 */
@Component({
  selector: '__PREFIX__-intensity-slider',
  templateUrl: './intensity-slider.html',
  styleUrl: './intensity-slider.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class IntensitySlider {
  /** Cómo se llama para un lector de pantalla: «Intensidad de fondo». */
  readonly label = input.required<string>();
  readonly value = input(100);

  readonly valueChange = output<number>();

  protected readonly min = MIN_INTENSITY;

  /** Cuánto de la barra va coloreado: de 0 % en el mínimo a 100 % en el máximo. */
  protected readonly fill = computed(() => ((this.value() - this.min) / (100 - this.min)) * 100);

  protected onInput(event: Event): void {
    this.valueChange.emit(Number((event.target as HTMLInputElement).value));
  }
}
