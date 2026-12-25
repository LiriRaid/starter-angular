import { CURRENCY_SYMBOL, formatPrice } from './format-price';

describe('formatPrice', () => {
  it('writes the amount with the currency, two decimals and the thousands apart', () => {
    expect(formatPrice(1234.5)).toBe(`${CURRENCY_SYMBOL} 1,234.50`);
    expect(formatPrice(0)).toBe(`${CURRENCY_SYMBOL} 0.00`);
  });
});
