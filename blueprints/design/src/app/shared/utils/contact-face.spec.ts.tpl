import { brandInitials, initials } from './contact-face';

describe('initials', () => {
  it('toma el primer nombre y el primer apellido', () => {
    expect(initials('Gonzalo Luis Castro Fuentes')).toBe('GC');
    expect(initials('  Julia   Ramos ')).toBe('JR');
    expect(initials('Ana María López')).toBe('AL');
    expect(initials('ana@example.test')).toBe('A');
  });
});

describe('brandInitials', () => {
  it('toma las dos primeras palabras de un negocio, también si van unidas con guiones', () => {
    expect(brandInitials('mi-tienda-nueva')).toBe('MT');
    expect(brandInitials('Casa Norte')).toBe('CN');
    expect(brandInitials('Lumen')).toBe('LU');
  });
});
