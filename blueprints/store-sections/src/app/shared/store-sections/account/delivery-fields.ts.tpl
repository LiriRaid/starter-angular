import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { SaInput } from '../../components/sa-input/sa-input';
import { SaTextarea } from '../../components/sa-textarea/sa-textarea';
import { DEFAULT_PHONE_COUNTRY, dialedPhone } from '../../utils/format-phone-number';
import type { DeliveryDetails } from './account-port';

export { dialedPhone };

export type DeliveryField = keyof DeliveryDetails;
export const EMPTY_DELIVERY: DeliveryDetails = { name: '', phone: '', region: '', city: '', address: '' };

const RULES: readonly (readonly [DeliveryField, (value: string) => boolean, string])[] = [
  ['name', (value) => value.length >= 2, 'Escribe tu nombre.'],
  // Con código de país, los números que cuentan son los de después.
  ['phone', (value) => /^[0-9+() -]{8,20}$/.test(value) && value.replace(/^\+\d+\s*/, '').replace(/\D/g, '').length >= 7, 'Escribe tu número de teléfono completo.'],
  ['region', (value) => value.length >= 2, 'Escribe tu provincia, estado o departamento.'],
  ['city', (value) => value.length >= 2, 'Escribe tu ciudad.'],
  ['address', (value) => value.length >= 5, 'Escribe tu dirección.'],
];

export const trimmedDelivery = (details: DeliveryDetails): DeliveryDetails =>
  Object.fromEntries(Object.entries(details).map(([key, value]) => [key, value.trim()])) as unknown as DeliveryDetails;

/** Lo primero que falta o está mal; vacío si todo sirve. */
export const deliveryProblem = (details: DeliveryDetails): string => RULES.find(([field, valid]) => !valid(details[field]))?.[2] ?? '';

/** Los datos de entrega: los mismos al guardar el perfil y al confirmar un pedido. */
@Component({
  selector: '__PREFIX__-delivery-fields',
  imports: [FormsModule, SaInput, SaTextarea],
  template: `
    <sa-input [inputId]="idPrefix() + '-name'" label="Nombre completo" variant="on" autocomplete="name" [maxlength]="120" [value]="value().name" [readonlyInput]="lockName()" (valueChange)="write('name', $event)" />
    <sa-input [inputId]="idPrefix() + '-phone'" label="Teléfono" variant="on" type="tel" placeholder="Ingresa tu número" autocomplete="tel-national" [phoneCountryPicker]="true" [defaultCountryIso2]="country" [maxlength]="16" [value]="value().phone" (valueChange)="write('phone', $event)" />
    <sa-input [inputId]="idPrefix() + '-region'" label="Provincia o departamento" variant="on" autocomplete="address-level1" [maxlength]="80" [value]="value().region" (valueChange)="write('region', $event)" />
    <sa-input [inputId]="idPrefix() + '-city'" label="Ciudad" variant="on" autocomplete="address-level2" [maxlength]="80" [value]="value().city" (valueChange)="write('city', $event)" />
    <sa-textarea [inputId]="idPrefix() + '-address'" label="Dirección" variant="on" autocomplete="street-address" [rows]="3" [maxlength]="300" [value]="value().address" (valueChange)="write('address', $event)" />
  `,
  // Los campos son hijos directos del formulario: su separación la pone él.
  host: { style: 'display: contents' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class DeliveryFields {
  /** El país con que abre el teléfono: el del negocio. */
  protected readonly country = DEFAULT_PHONE_COUNTRY.iso2;
  readonly idPrefix = input.required<string>();
  readonly value = input.required<DeliveryDetails>();
  /** Con cuenta, el nombre es el suyo: cada cuenta es de una persona. */
  readonly lockName = input(false);
  readonly changed = output<{ readonly field: DeliveryField; readonly value: string }>();

  protected write(field: DeliveryField, value: string): void {
    this.changed.emit({ field, value });
  }
}
