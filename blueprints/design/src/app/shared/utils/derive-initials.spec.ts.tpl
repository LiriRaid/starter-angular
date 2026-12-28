import { describe, expect, it } from 'vitest';
import { deriveInitials } from './derive-initials';

describe('deriveInitials', () => {
  it('toma el primer nombre y el primer apellido', () => {
    expect(deriveInitials('Gonzalo Luis Castro Fuentes')).toBe('GC');
    expect(deriveInitials('Ana María López')).toBe('AL');
    expect(deriveInitials('  Julia   Ramos ')).toBe('JR');
  });

  it('usa las primeras dos letras cuando es una sola palabra', () => {
    expect(deriveInitials('Gonzalo')).toBe('GO');
  });

  it('siempre retorna en mayúsculas y nada sin nombre', () => {
    expect(deriveInitials('gonzalo castro')).toBe('GC');
    expect(deriveInitials('   ')).toBe('');
  });
});
