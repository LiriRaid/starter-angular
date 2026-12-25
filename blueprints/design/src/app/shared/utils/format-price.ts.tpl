/** El símbolo de la moneda del negocio: cámbialo por el tuyo (`€`, `L`, `S/`…). El panel y la tienda lo usan igual. */
export const CURRENCY_SYMBOL = '$';

/** Un precio con la moneda del negocio y los miles separados, p. ej. `$ 1,234.50`. */
export function formatPrice(amount: number): string {
  const text = amount.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  return `${CURRENCY_SYMBOL} ${text}`;
}
