import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { DesignPreferencesService } from '../../core/design-preferences/design-preferences.service';

/** Página de ejemplo: agrupa las secciones de configuración (`general`, `notifications`). */
@Component({
  selector: '__PREFIX__-settings',
  imports: [RouterLink, RouterLinkActive, RouterOutlet],
  templateUrl: './settings.html',
  styleUrl: './settings.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Settings {
  protected readonly designPreferences = inject(DesignPreferencesService);
}
