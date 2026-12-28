import { slugify } from './slugify';

describe('slugify', () => {
  it('pasa a minúsculas y une las palabras con guiones', () => {
    expect(slugify('Hello World')).toBe('hello-world');
  });

  it('quita los acentos', () => {
    expect(slugify('Café del Mar')).toBe('cafe-del-mar');
    expect(slugify('Ñandú')).toBe('nandu');
  });

  it('convierte cualquier tira de otros caracteres en un solo guion', () => {
    expect(slugify('+504 9999 0000')).toBe('504-9999-0000');
    expect(slugify('a --- b!!c')).toBe('a-b-c');
  });

  it('no empieza ni termina con un guion', () => {
    expect(slugify('  ¡Hola!  ')).toBe('hola');
    expect(slugify('***')).toBe('');
  });
});
