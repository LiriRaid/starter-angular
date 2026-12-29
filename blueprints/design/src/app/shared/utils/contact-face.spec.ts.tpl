import { initials } from './contact-face';

describe('initials', () => {
  it('toma el primer nombre y el primer apellido', () => {
    expect(initials('Gonzalo Luis Castro Fuentes')).toBe('GC');
    expect(initials('  Julia   Ramos ')).toBe('JR');
    expect(initials('Ana María López')).toBe('AL');
    expect(initials('ana@example.test')).toBe('A');
  });
});
