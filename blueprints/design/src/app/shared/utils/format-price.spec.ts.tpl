import { CURRENCIES, CURRENCY_CODE, CURRENCY_SYMBOL, formatPrice } from './format-price';

describe('formatPrice', () => {
  it('writes the amount with the currency, two decimals and the thousands apart', () => {
    expect(formatPrice(1234.5)).toBe(`${CURRENCY_SYMBOL} 1,234.50`);
    expect(formatPrice(0)).toBe(`${CURRENCY_SYMBOL} 0.00`);
  });

  it('takes the symbol from the chosen currency, every one listed by its ISO 4217 code', () => {
    expect(CURRENCY_SYMBOL).toBe(CURRENCIES[CURRENCY_CODE]);
    expect(CURRENCIES).toMatchObject({ USD: '$', HNL: 'L' });
    for (const code of Object.keys(CURRENCIES)) expect(code).toMatch(/^[A-Z]{3}$/);
  });
});
