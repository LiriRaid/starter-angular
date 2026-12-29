import { ChangeDetectionStrategy, Component, signal } from '@angular/core';

/**
 * Se renderiza en el servidor y el navegador lo hidrata solo cuando entra en pantalla, porque la
 * página de inicio lo declara dentro de `@defer (hydrate on viewport)`.
 */
@Component({
  selector: '__PREFIX__-home-details',
  templateUrl: './home-details.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class HomeDetails {
  protected readonly clicks = signal(0);

  protected increment(): void {
    this.clicks.update((count) => count + 1);
  }
}
