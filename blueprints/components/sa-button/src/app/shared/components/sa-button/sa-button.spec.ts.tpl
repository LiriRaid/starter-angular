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

  it('keeps width classes on the host and text classes on the label', () => {
    fixture.componentRef.setInput('styleClass', 'w-full text-caption-1-bold rounded-lg');
    fixture.detectChanges();

    expect(component.hostClass()).toBe('block w-full');
    expect(component.buttonClass()).toContain('rounded-lg');
    expect(component.buttonClass()).not.toContain('text-caption-1-bold');
    expect(component.computedLabelClass()).toContain('text-caption-1-bold');
  });

  it('emits the click event through the custom output', () => {
    const clickEvent = new MouseEvent('click');
    const emitSpy = vi.spyOn(component.onClick, 'emit');

    component.handleClick(clickEvent);

    expect(emitSpy).toHaveBeenCalledWith(clickEvent);
  });

  it('associates a footer submit button with its form by id', () => {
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

  it('isDisabled returns true when disabled input is true', () => {
    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();

    expect(component.isDisabled()).toBe(true);
  });

  it('isDisabled returns true when loading input is true', () => {
    fixture.componentRef.setInput('loading', true);
    fixture.detectChanges();

    expect(component.isDisabled()).toBe(true);
  });

  it('isDisabled returns false when both disabled and loading are false', () => {
    fixture.componentRef.setInput('disabled', false);
    fixture.componentRef.setInput('loading', false);
    fixture.detectChanges();

    expect(component.isDisabled()).toBe(false);
  });

  // ── handleClick when disabled ───────────────────────────────────────────────

  it('handleClick does NOT emit when isDisabled is true (disabled input)', () => {
    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();

    const emitSpy = vi.spyOn(component.onClick, 'emit');
    const clickEvent = new MouseEvent('click');
    component.handleClick(clickEvent);

    expect(emitSpy).not.toHaveBeenCalled();
  });

  it('handleClick does NOT emit when isDisabled is true (loading input)', () => {
    fixture.componentRef.setInput('loading', true);
    fixture.detectChanges();

    const emitSpy = vi.spyOn(component.onClick, 'emit');
    const clickEvent = new MouseEvent('click');
    component.handleClick(clickEvent);

    expect(emitSpy).not.toHaveBeenCalled();
  });

  // ── isIconOnly ──────────────────────────────────────────────────────────────

  it('isIconOnly is true when there is an icon and no label or badge', () => {
    fixture.componentRef.setInput('icon', 'Search');
    fixture.componentRef.setInput('label', '');
    fixture.componentRef.setInput('badge', null);
    fixture.detectChanges();

    expect(component.isIconOnly()).toBe(true);
  });

  it('isIconOnly is false when there is an icon and a label', () => {
    fixture.componentRef.setInput('icon', 'Search');
    fixture.componentRef.setInput('label', 'Buscar');
    fixture.detectChanges();

    expect(component.isIconOnly()).toBe(false);
  });

  it('isIconOnly is false when there is an icon and a badge', () => {
    fixture.componentRef.setInput('icon', 'Bell');
    fixture.componentRef.setInput('label', '');
    fixture.componentRef.setInput('badge', '3');
    fixture.detectChanges();

    expect(component.isIconOnly()).toBe(false);
  });

  // ── isOutlined ──────────────────────────────────────────────────────────────

  it('isOutlined is true when outlined input is true', () => {
    fixture.componentRef.setInput('outlined', true);
    fixture.detectChanges();

    expect(component.isOutlined()).toBe(true);
  });

  it('isOutlined is true when variant is "outlined"', () => {
    fixture.componentRef.setInput('variant', 'outlined');
    fixture.detectChanges();

    expect(component.isOutlined()).toBe(true);
  });

  it('isOutlined is false when neither outlined nor variant is set', () => {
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

describe('SaButton default of the application', () => {
  let fixture: ComponentFixture<SaButton>;
  let component: SaButton;
  let defaults: ComponentDefaultsService;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [SaButton] }).compileComponents();
    defaults = TestBed.inject(ComponentDefaultsService);
    fixture = TestBed.createComponent(SaButton);
    component = fixture.componentInstance;
  });

  it('looks the same as always while no default is set', () => {
    fixture.detectChanges();
    expect(component.buttonClass()).toBe('sa-btn sa-btn-medium');
    expect(component.isOutlined()).toBe(false);
    expect(component.isTextVariant()).toBe(false);
    expect(component.isDashed()).toBe(false);
  });

  it('takes the size of the default when the button does not say one', () => {
    defaults.set({ button: { size: 'small' } });
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-small');
    expect(component.buttonClass()).not.toContain('sa-btn-medium');
  });

  it('keeps the size the button says over the default', () => {
    defaults.set({ button: { size: 'small' } });
    fixture.componentRef.setInput('size', 'large');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-large');
    expect(component.buttonClass()).not.toContain('sa-btn-small');
  });

  it('takes the severity of the default, and the one the button says wins', () => {
    defaults.set({ button: { severity: 'danger' } });
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-danger');
    fixture.componentRef.setInput('severity', 'secondary');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-secondary');
    expect(component.buttonClass()).not.toContain('sa-btn-danger');
  });

  it('takes the mode of the default: outlined, text or dashed', () => {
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

  it('keeps the mode the button says over the default, with the variant or with the flags', () => {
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

  it('follows a change of the default while it is shown', () => {
    fixture.detectChanges();
    defaults.set({ button: { size: 'xsmall', severity: 'success' } });
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-xsmall');
    expect(component.buttonClass()).toContain('sa-btn-success');
    defaults.set({});
    fixture.detectChanges();
    expect(component.buttonClass()).toBe('sa-btn sa-btn-medium');
  });

  it('does not size a button whose icon is stacked, with or without a default', () => {
    defaults.set({ button: { size: 'small' } });
    fixture.componentRef.setInput('iconPos', 'top');
    fixture.componentRef.setInput('icon', 'Home');
    fixture.detectChanges();
    expect(component.buttonClass()).toContain('sa-btn-icon-stacked');
    expect(component.buttonClass()).not.toContain('sa-btn-small');
  });
});
