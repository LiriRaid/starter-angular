/** Las monedas que se pueden elegir, por su código ISO 4217, con el símbolo que llevan los precios. Agrega la tuya si falta. */
export const CURRENCIES = {
  USD: '$',
  HNL: 'L',
  EUR: '€',
  MXN: '$',
  GTQ: 'Q',
  CRC: '₡',
  NIO: 'C$',
  DOP: 'RD$',
  COP: '$',
  PEN: 'S/',
  CLP: '$',
  ARS: '$',
} as const;

/** La moneda del negocio: elige una de la lista. El panel y la tienda la usan igual. */
export const CURRENCY_CODE: keyof typeof CURRENCIES = 'USD';

/** Su símbolo, el que se escribe delante de cada precio. */
export const CURRENCY_SYMBOL: string = CURRENCIES[CURRENCY_CODE];

/** Un precio con la moneda del negocio y los miles separados, p. ej. `$ 1,234.50`. */
export function formatPrice(amount: number): string {
  const text = amount.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  return `${CURRENCY_SYMBOL} ${text}`;
}
