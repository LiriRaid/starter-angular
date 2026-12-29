import { CURRENCIES, CURRENCY_CODE, CURRENCY_SYMBOL, formatPrice } from './format-price';

describe('formatPrice', () => {
  it('escribe el importe con la moneda, dos decimales y los miles separados', () => {
    expect(formatPrice(1234.5)).toBe(`${CURRENCY_SYMBOL} 1,234.50`);
    expect(formatPrice(0)).toBe(`${CURRENCY_SYMBOL} 0.00`);
  });

  it('toma el símbolo de la moneda elegida, todas listadas por su código ISO 4217', () => {
    expect(CURRENCY_SYMBOL).toBe(CURRENCIES[CURRENCY_CODE]);
    expect(CURRENCIES).toMatchObject({ USD: '$', HNL: 'L' });
    for (const code of Object.keys(CURRENCIES)) expect(code).toMatch(/^[A-Z]{3}$/);
  });
});
