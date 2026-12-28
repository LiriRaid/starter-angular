import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { ComponentDefaultsService } from '@core/component-defaults/component-defaults';
import { SaButton } from './sa-button';

describe('SaButton', () => {
  let fixture: ComponentFixture<SaButton>;
  let component: SaButton;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SaButton],
    }).compileComponents();

    fixture = TestBed.createComponent(SaButton);
    component = fixture.componentInstance;
  });

  it('mantiene las clases de ancho en el host y las de texto en la etiqueta', () => {
    fixture.componentRef.setInput('styleClass', 'w-full text-caption-1-bold rounded-lg');
    fixture.detectChanges();

    expect(component.hostClass()).toBe('block w-full');
    expect(component.buttonClass()).toContain('rounded-lg');
    expect(component.buttonClass()).not.toContain('text-caption-1-bold');
    expect(component.computedLabelClass()).toContain('text-caption-1-bold');
  });

  it('emite el evento de clic por la salida propia', () => {
    const clickEvent = new MouseEvent('click');
    const emitSpy = vi.spyOn(component.onClick, 'emit');

    component.handleClick(clickEvent);

    expect(emitSpy).toHaveBeenCalledWith(clickEvent);
  });

  it('asocia por id un botón de envío del pie con su formulario', () => {
    fixture.componentRef.setInput('type', 'submit');
    fixture.componentRef.setInput('form', 'role-editor-form');
    fixture.detectChanges();
    const button = fixture.nativeElement.querySelector('button') as HTMLButtonElement;
    expect(button.type).toBe('submit');
    expect(button.getAttribute('form')).toBe('role-editor-form');
  });

  it('no emite aria-pressed por defecto y lo anuncia solo cuando el botón es de alternar', () => {
    fixture.detectChanges();
    const button = (): HTMLButtonElement => fixture.nativeElement.querySelector('button');
    expect(button().hasAttribute('aria-pressed')).toBe(false);

    fixture.componentRef.setInput('ariaPressed', true);
    fixture.detectChanges();
    expect(button().getAttribute('aria-pressed')).toBe('true');

    fixture.componentRef.setInput('ariaPressed', false);
    fixture.detectChanges();
    expect(button().getAttribute('aria-pressed')).toBe('false');
  });

  // ── isDisabled ──────────────────────────────────────────────────────────────

  it('isDisabled devuelve true cuando la entrada disabled es true', () => {
    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();

    expect(component.isDisabled()).toBe(true);
  });

  it('isDisabled devuelve true cuando la entrada loading es true', () => {
    fixture.componentRef.setInput('loading', true);
    fixture.detectChanges();

    expect(component.isDisabled()).toBe(true);
  });

  it('isDisabled devuelve false cuando disabled y loading son false', () => {
    fixture.componentRef.setInput('disabled', false);
    fixture.componentRef.setInput('loading', false);
    fixture.detectChanges();

    expect(component.isDisabled()).toBe(false);
  });

  // ── handleClick deshabilitado ───────────────────────────────────────────────

  it('handleClick NO emite cuando isDisabled es true (entrada disabled)', () => {
    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();

    const emitSpy = vi.spyOn(component.onClick, 'emit');
    const clickEvent = new MouseEvent('click');
    component.handleClick(clickEvent);

    expect(emitSpy).not.toHaveBeenCalled();
  });

  it('handleClick NO emite cuando isDisabled es true (entrada loading)', () => {
    fixture.componentRef.setInput('loading', true);
    fixture.detectChanges();

    const emitSpy = vi.spyOn(component.onClick, 'emit');
    const clickEvent = new MouseEvent('click');
    component.handleClick(clickEvent);

    expect(emitSpy).not.toHaveBeenCalled();
  });

  // ── isIconOnly ──────────────────────────────────────────────────────────────

  it('isIconOnly es true cuando hay icono y ni etiqueta ni distintivo', () => {
    fixture.componentRef.setInput('icon', 'Search');
    fixture.componentRef.setInput('label', '');
    fixture.componentRef.setInput('badge', null);
    fixture.detectChanges();

    expect(component.isIconOnly()).toBe(true);
  });

  it('isIconOnly es false cuando hay icono y etiqueta', () => {
    fixture.componentRef.setInput('icon', 'Search');
    fixture.componentRef.setInput('label', 'Buscar');
    fixture.detectChanges();

    expect(component.isIconOnly()).toBe(false);
  });

  it('isIconOnly es false cuando hay icono y distintivo', () => {
    fixture.componentRef.setInput('icon', 'Bell');
    fixture.componentRef.setInput('label', '');
    fixture.componentRef.setInput('badge', '3');
    fixture.detectChanges();

    expect(component.isIconOnly()).toBe(false);
  });

  // ── isOutlined ──────────────────────────────────────────────────────────────

  it('isOutlined es true cuando la entrada outlined es true', () => {
    fixture.componentRef.setInput('outlined', true);
    fixture.detectChanges();

    expect(component.isOutlined()).toBe(true);
  });

  it('isOutlined es true cuando variant es "outlined"', () => {
    fixture.componentRef.setInput('variant', 'outlined');
    fixture.detectChanges();

    expect(component.isOutlined()).toBe(true);
  });

  it('isOutlined es false cuando no se indica outlined ni variant', () => {
    fixture.detectChanges();

    expect(component.isOutlined()).toBe(false);
  });

  it('rounded añade la clase de radio y sin él no cambia el borde por defecto', () => {
    fixture.detectChanges();
    expect(component.buttonClass()).not.toContain('sa-btn-r-');

    fixture.componentRef.setInput('rounded', 'lg');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-r-lg');

    fixture.componentRef.setInput('rounded', 'full');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-r-full');
    expect(component.buttonClass()).not.toContain('sa-btn-r-lg');
  });
});

describe('valor por defecto de SaButton en la aplicación', () => {
  let fixture: ComponentFixture<SaButton>;
  let component: SaButton;
  let defaults: ComponentDefaultsService;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [SaButton] }).compileComponents();
    defaults = TestBed.inject(ComponentDefaultsService);
    fixture = TestBed.createComponent(SaButton);
    component = fixture.componentInstance;
  });

  it('se ve igual que siempre mientras no haya valor por defecto', () => {
    fixture.detectChanges();
    expect(component.buttonClass()).toBe('sa-btn sa-btn-medium');
    expect(component.isOutlined()).toBe(false);
    expect(component.isTextVariant()).toBe(false);
    expect(component.isDashed()).toBe(false);
  });

  it('toma el tamaño por defecto cuando el botón no dice uno', () => {
    defaults.set({ button: { size: 'small' } });
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-small');
    expect(component.buttonClass()).not.toContain('sa-btn-medium');
  });

  it('conserva el tamaño que dice el botón sobre el de defecto', () => {
    defaults.set({ button: { size: 'small' } });
    fixture.componentRef.setInput('size', 'large');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-large');
    expect(component.buttonClass()).not.toContain('sa-btn-small');
  });

  it('toma la severidad por defecto, y gana la que dice el botón', () => {
    defaults.set({ button: { severity: 'danger' } });
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-danger');
    fixture.componentRef.setInput('severity', 'secondary');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-secondary');
    expect(component.buttonClass()).not.toContain('sa-btn-danger');
  });

  it('toma el modo por defecto: contorno, texto o discontinuo', () => {
    defaults.set({ button: { variant: 'outlined' } });
    fixture.detectChanges();
    expect(component.isOutlined()).toBe(true);
    expect(component.buttonClass()).toContain('sa-btn-outlined');
    defaults.set({ button: { variant: 'text' } });
    fixture.detectChanges();
    expect(component.isTextVariant()).toBe(true);
    expect(component.isOutlined()).toBe(false);
    defaults.set({ button: { variant: 'dashed' } });
    fixture.detectChanges();
    expect(component.isDashed()).toBe(true);
    expect(component.buttonClass()).toContain('sa-btn-dashed');
  });

  it('conserva el modo que dice el botón sobre el de defecto, con variant o con las banderas', () => {
    defaults.set({ button: { variant: 'outlined' } });
    fixture.componentRef.setInput('variant', 'text');
    fixture.detectChanges();
    expect(component.isTextVariant()).toBe(true);
    expect(component.isOutlined()).toBe(false);

    fixture.componentRef.setInput('variant', undefined);
    fixture.componentRef.setInput('text', true);
    fixture.detectChanges();
    expect(component.isTextVariant()).toBe(true);
    expect(component.isOutlined()).toBe(false);
  });

  it('sigue un cambio del valor por defecto mientras se muestra', () => {
    fixture.detectChanges();
    defaults.set({ button: { size: 'xsmall', severity: 'success' } });
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-xsmall');
    expect(component.buttonClass()).toContain('sa-btn-success');
    defaults.set({});
    fixture.detectChanges();
    expect(component.buttonClass()).toBe('sa-btn sa-btn-medium');
  });

  it('no cambia el tamaño de un botón con el icono apilado, con o sin valor por defecto', () => {
    defaults.set({ button: { size: 'small' } });
    fixture.componentRef.setInput('iconPos', 'top');
    fixture.componentRef.setInput('icon', 'Home');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-icon-stacked');
    expect(component.buttonClass()).not.toContain('sa-btn-small');
  });
});
