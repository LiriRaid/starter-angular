import { TestBed } from '@angular/core/testing';
import {
  COMPONENT_DEFAULTS_SCHEMA,
  ComponentDefaultsService,
  SA_COMPONENT_DEFAULTS,
  injectComponentDefaults,
  sameComponentDefaults,
  sanitizeComponentDefaults,
} from './component-defaults';

describe('sanitizeComponentDefaults', () => {
  it('conserva los valores que permite el esquema', () => {
    const defaults = {
      button: { size: 'small', severity: 'danger', variant: 'outlined' },
      input: { variant: 'in' },
    };
    expect(sanitizeComponentDefaults(defaults)).toEqual(defaults);
  });

  it('está vacío con cualquier cosa que no sea un objeto', () => {
    for (const value of [undefined, null, 'button', 7, true, [], [['button', { size: 'small' }]]]) {
      expect(sanitizeComponentDefaults(value)).toEqual({});
    }
  });

  it('descarta un componente que el esquema no conoce, una propiedad que no conoce y un valor que no permite', () => {
    expect(
      sanitizeComponentDefaults({
        carousel: { size: 'small' },
        button: { size: 'gigantic', severity: 'danger', color: 'red', variant: 3 },
        input: { variant: 'in', required: true },
      }),
    ).toEqual({ button: { severity: 'danger' }, input: { variant: 'in' } });
  });

  it('descarta un componente que se queda sin ninguna propiedad válida', () => {
    expect(
      sanitizeComponentDefaults({ button: { size: 'gigantic' }, select: 'compact', popover: null }),
    ).toEqual({});
  });

  it('nunca toma una clave de Object.prototype ni una propiedad heredada', () => {
    const inherited = Object.create({ button: { size: 'small' } }) as object;
    expect(sanitizeComponentDefaults(inherited)).toEqual({});
    expect(
      sanitizeComponentDefaults(
        JSON.parse(
          '{"__proto__":{"size":"small"},"constructor":{"size":"small"},"button":{"__proto__":{"size":"small"},"severity":"success"}}',
        ),
      ),
    ).toEqual({ button: { severity: 'success' } });
    expect(({} as Record<string, unknown>)['size']).toBeUndefined();
  });

  it('no guarda una referencia a lo que recibió', () => {
    const received = { button: { size: 'small' } };
    const cleaned = sanitizeComponentDefaults(received);
    received.button.size = 'large';
    expect(cleaned).toEqual({ button: { size: 'small' } });
  });

  it('acepta, para cada componente del esquema, exactamente los valores que lista', () => {
    for (const [component, properties] of Object.entries(COMPONENT_DEFAULTS_SCHEMA)) {
      for (const [property, allowed] of Object.entries(properties)) {
        for (const value of allowed)
          expect(sanitizeComponentDefaults({ [component]: { [property]: value } })).toEqual({
            [component]: { [property]: value },
          });
        expect(
          sanitizeComponentDefaults({ [component]: { [property]: '__not-a-value__' } }),
        ).toEqual({});
      }
    }
  });
});

describe('sameComponentDefaults', () => {
  it('compara por valor, no por referencia', () => {
    expect(
      sameComponentDefaults({ button: { size: 'small' } }, { button: { size: 'small' } }),
    ).toBe(true);
    expect(sameComponentDefaults({}, {})).toBe(true);
  });

  it('distingue un valor distinto, una propiedad que falta y un componente que falta', () => {
    expect(
      sameComponentDefaults({ button: { size: 'small' } }, { button: { size: 'large' } }),
    ).toBe(false);
    expect(
      sameComponentDefaults(
        { button: { size: 'small' } },
        { button: { size: 'small', severity: 'danger' } },
      ),
    ).toBe(false);
    expect(sameComponentDefaults({ button: { size: 'small' } }, {})).toBe(false);
    expect(sameComponentDefaults({}, { input: { variant: 'in' } })).toBe(false);
  });

  it('no le importa el orden de las claves', () => {
    expect(
      sameComponentDefaults(
        { button: { size: 'small', severity: 'danger' }, input: { variant: 'in' } },
        { input: { variant: 'in' }, button: { severity: 'danger', size: 'small' } },
      ),
    ).toBe(true);
  });
});

describe('ComponentDefaultsService', () => {
  let service: ComponentDefaultsService;

  beforeEach(() => {
    TestBed.resetTestingModule();
    service = TestBed.inject(ComponentDefaultsService);
  });

  it('empieza sin valores por defecto: cada componente conserva el suyo', () => {
    expect(service.defaults()).toEqual({});
  });

  it('conserva solo los valores válidos que se le dan', () => {
    service.set({ button: { size: 'small', severity: 'nope' }, ghost: { size: 'small' } });
    expect(service.defaults()).toEqual({ button: { size: 'small' } });
  });

  it('reemplaza lo que tenía, así un valor que ya no está vuelve al del componente', () => {
    service.set({ button: { size: 'small' }, input: { variant: 'in' } });
    service.set({ input: { variant: 'over' } });
    expect(service.defaults()).toEqual({ input: { variant: 'over' } });
    service.set({});
    expect(service.defaults()).toEqual({});
  });

  it('conserva el mismo valor cuando lo que se le da es igual, así nada que lo lea se vuelve a ejecutar', () => {
    service.set({ button: { size: 'small' } });
    const before = service.defaults();
    service.set({ button: { size: 'small' } });
    expect(service.defaults()).toBe(before);
  });

  it('da los valores de un componente, o ninguno', () => {
    service.set({ button: { size: 'small' } });
    expect(service.of('button')).toEqual({ size: 'small' });
    expect(service.of('input')).toEqual({});
  });

  it('es lo que lee el token SA_COMPONENT_DEFAULTS, así un proyecto puede reemplazarlo', () => {
    service.set({ button: { size: 'large' } });
    expect(TestBed.inject(SA_COMPONENT_DEFAULTS)()).toEqual({ button: { size: 'large' } });
    TestBed.resetTestingModule();
    TestBed.configureTestingModule({
      providers: [
        { provide: SA_COMPONENT_DEFAULTS, useValue: () => ({ input: { variant: 'in' } }) },
      ],
    });
    expect(TestBed.inject(SA_COMPONENT_DEFAULTS)()).toEqual({ input: { variant: 'in' } });
  });
});

describe('injectComponentDefaults', () => {
  it('sigue los valores de su componente mientras cambian', () => {
    const service = TestBed.inject(ComponentDefaultsService);
    const button = TestBed.runInInjectionContext(() => injectComponentDefaults('button'));
    expect(button()).toEqual({});
    service.set({ button: { size: 'small' }, input: { variant: 'in' } });
    expect(button()).toEqual({ size: 'small' });
    service.set({ input: { variant: 'in' } });
    expect(button()).toEqual({});
  });

  it('conserva el mismo valor mientras no cambian los de su componente', () => {
    const service = TestBed.inject(ComponentDefaultsService);
    const button = TestBed.runInInjectionContext(() => injectComponentDefaults('button'));
    service.set({ button: { size: 'small' } });
    const before = button();
    service.set({ button: { size: 'small' }, input: { variant: 'in' } });
    expect(button()).toBe(before);
  });
});
