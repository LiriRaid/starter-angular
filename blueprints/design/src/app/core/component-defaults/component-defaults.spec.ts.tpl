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
  it('keeps the values the schema allows', () => {
    const defaults = {
      button: { size: 'small', severity: 'danger', variant: 'outlined' },
      input: { variant: 'in' },
    };
    expect(sanitizeComponentDefaults(defaults)).toEqual(defaults);
  });

  it('is empty for anything that is not an object', () => {
    for (const value of [undefined, null, 'button', 7, true, [], [['button', { size: 'small' }]]]) {
      expect(sanitizeComponentDefaults(value)).toEqual({});
    }
  });

  it('drops a component the schema does not know, a property it does not know and a value it does not allow', () => {
    expect(
      sanitizeComponentDefaults({
        carousel: { size: 'small' },
        button: { size: 'gigantic', severity: 'danger', color: 'red', variant: 3 },
        input: { variant: 'in', required: true },
      }),
    ).toEqual({ button: { severity: 'danger' }, input: { variant: 'in' } });
  });

  it('drops a component that is left with no valid property', () => {
    expect(
      sanitizeComponentDefaults({ button: { size: 'gigantic' }, select: 'compact', popover: null }),
    ).toEqual({});
  });

  it('never takes a key of Object.prototype or a property that is inherited', () => {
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

  it('does not keep a reference to what it received', () => {
    const received = { button: { size: 'small' } };
    const cleaned = sanitizeComponentDefaults(received);
    received.button.size = 'large';
    expect(cleaned).toEqual({ button: { size: 'small' } });
  });

  it('accepts, for every component of the schema, exactly the values it lists', () => {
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
  it('compares by value, not by reference', () => {
    expect(
      sameComponentDefaults({ button: { size: 'small' } }, { button: { size: 'small' } }),
    ).toBe(true);
    expect(sameComponentDefaults({}, {})).toBe(true);
  });

  it('tells a different value, a missing property and a missing component apart', () => {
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

  it('does not care about the order of the keys', () => {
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

  it('starts with no default: every component keeps its own', () => {
    expect(service.defaults()).toEqual({});
  });

  it('keeps only the valid defaults it is given', () => {
    service.set({ button: { size: 'small', severity: 'nope' }, ghost: { size: 'small' } });
    expect(service.defaults()).toEqual({ button: { size: 'small' } });
  });

  it('replaces what it had, so a default that is no longer there goes back to the component', () => {
    service.set({ button: { size: 'small' }, input: { variant: 'in' } });
    service.set({ input: { variant: 'over' } });
    expect(service.defaults()).toEqual({ input: { variant: 'over' } });
    service.set({});
    expect(service.defaults()).toEqual({});
  });

  it('keeps the same value when what it is given is the same, so nothing that reads it is run again', () => {
    service.set({ button: { size: 'small' } });
    const before = service.defaults();
    service.set({ button: { size: 'small' } });
    expect(service.defaults()).toBe(before);
  });

  it('gives the defaults of one component, or none', () => {
    service.set({ button: { size: 'small' } });
    expect(service.of('button')).toEqual({ size: 'small' });
    expect(service.of('input')).toEqual({});
  });

  it('is what the token SA_COMPONENT_DEFAULTS reads, so a project can replace it', () => {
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
  it('follows the defaults of its component while they change', () => {
    const service = TestBed.inject(ComponentDefaultsService);
    const button = TestBed.runInInjectionContext(() => injectComponentDefaults('button'));
    expect(button()).toEqual({});
    service.set({ button: { size: 'small' }, input: { variant: 'in' } });
    expect(button()).toEqual({ size: 'small' });
    service.set({ input: { variant: 'in' } });
    expect(button()).toEqual({});
  });

  it('keeps the same value while the defaults of its component do not change', () => {
    const service = TestBed.inject(ComponentDefaultsService);
    const button = TestBed.runInInjectionContext(() => injectComponentDefaults('button'));
    service.set({ button: { size: 'small' } });
    const before = button();
    service.set({ button: { size: 'small' }, input: { variant: 'in' } });
    expect(button()).toBe(before);
  });
});
