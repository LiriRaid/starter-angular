import { asRef, inputsOf, snippet } from './ui-system.code';

describe('código del ui-system', () => {
  it('escribe los textos como atributos y los números y booleanos como enlaces', () => {
    expect(snippet('sa-button', { label: 'Guardar', size: 'xsmall' })).toBe('<sa-button label="Guardar" size="xsmall" />');
    expect(snippet('sa-avatar', { label: 'AB', size: 40 })).toBe('<sa-avatar label="AB" [size]="40" />');
    expect(snippet('sa-toggle', { checked: true, disabled: false })).toBe('<sa-toggle checked [disabled]="false" />');
  });

  it('escribe una referencia como enlace al nombre que lleva', () => {
    expect(snippet('sa-select', { label: 'Plan', options: asRef('plans', [{ label: 'Pro', value: 'pro' }]) })).toBe('<sa-select label="Plan" [options]="plans" />');
  });

  it('pone el contenido entre las etiquetas', () => {
    expect(snippet('sa-modal', { title: 'Título' }, 'Contenido')).toBe('<sa-modal title="Título">Contenido</sa-modal>');
  });

  it('sangra un contenido de varias líneas entre las etiquetas', () => {
    expect(snippet('sa-drawer', { position: 'right' }, '<h3 drawer-header>Título</h3>\nContenido')).toBe('<sa-drawer position="right">\n  <h3 drawer-header>Título</h3>\n  Contenido\n</sa-drawer>');
  });

  it('parte una etiqueta larga en un atributo por línea', () => {
    const code = snippet('sa-input', { label: 'Un campo con una etiqueta bastante larga', placeholder: 'Y un texto de ayuda igual de largo', type: 'number' });
    expect(code.split('\n')).toEqual(['<sa-input', '  label="Un campo con una etiqueta bastante larga"', '  placeholder="Y un texto de ayuda igual de largo"', '  type="number"', '/>']);
  });

  it('convierte las referencias en los valores simples que recibe el componente', () => {
    const plans = [{ label: 'Pro', value: 'pro' }];
    expect(inputsOf({ label: 'Plan', options: asRef('plans', plans), size: 3 })).toEqual({ label: 'Plan', options: plans, size: 3 });
  });
});
