import { initials } from './contact-face';

describe('initials', () => {
  it('takes the first name and the first surname', () => {
    expect(initials('Gonzalo Luis Castro Fuentes')).toBe('GC');
    expect(initials('  Julia   Ramos ')).toBe('JR');
    expect(initials('Ana María López')).toBe('AL');
    expect(initials('ana@example.test')).toBe('A');
  });
});
