import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { SaIcon } from '../sa-icon/sa-icon';

/** Los colores de estado del tema: lo activo en verde, lo inactivo en ámbar, lo apagado en gris y lo bloqueado en rojo. */
export const STATE_COLORS = {
  active: 'var(--app-status-online)',
  inactive: 'var(--app-status-away)',
  disabled: 'var(--app-text-subtle)',
  blocked: 'var(--app-status-busy)',
} as const;

/** Un dato corto encerrado en una píldora de su color, con su icono si lo lleva. */
@Component({
  selector: 'sa-chip',
  imports: [SaIcon],
  template: `
    @if (icon(); as name) {
      <sa-icon [name]="name" size="13" />
    }
    <ng-content />
  `,
  host: { class: 'text-caption-2-bold', '[style.--sa-chip-color]': 'color()' },
  styles: `
    :host {
      display: inline-flex;
      align-items: center;
      gap: 0.375rem;
      padding: 0.1875rem 0.625rem;
      border: 1px solid color-mix(in srgb, var(--sa-chip-color) 24%, transparent);
      border-radius: 999px;
      background: color-mix(in srgb, var(--sa-chip-color) 14%, transparent);
      /* Se mezcla con el texto del tema: el ámbar o el verde solos no se leen sobre claro. */
      color: color-mix(in srgb, var(--sa-chip-color) 60%, var(--app-text-color));
      white-space: nowrap;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaChip {
  readonly color = input.required<string>();
  readonly icon = input('');
}
