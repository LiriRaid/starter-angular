import { ComponentFixture, TestBed } from '@angular/core/testing';

import { SaModal } from './sa-modal';

describe('SaModal', () => {
  let fixture: ComponentFixture<SaModal>;
  let component: SaModal;

  beforeEach(async () => {
    TestBed.overrideComponent(SaModal, {
      set: {
        imports: [],
        template: '',
      },
    });

    await TestBed.configureTestingModule({
      imports: [SaModal],
    }).compileComponents();

    fixture = TestBed.createComponent(SaModal);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  it('empieza oculto por defecto', () => {
    expect(component.visible()).toBe(false);
  });

  it('pone visible en false y emite hide cuando se llama a close', () => {
    component.visible.set(true);
    const emitSpy = vi.spyOn(component.hide, 'emit');

    component.close();

    expect(component.visible()).toBe(false);
    expect(emitSpy).toHaveBeenCalled();
  });

  it('por defecto usa la variante "default"', () => {
    expect(component.variant()).toBe('default');
  });

  it('refleja el modelo visible cuando se pone desde fuera', () => {
    fixture.componentRef.setInput('title', 'Detalle');
    component.visible.set(true);

    expect(component.visible()).toBe(true);
    expect(component.title()).toBe('Detalle');
  });

  it('onBackdropClick no cierra cuando closable es false', () => {
    fixture.componentRef.setInput('closable', false);
    fixture.detectChanges();
    component.visible.set(true);

    component.onBackdropClick();

    expect(component.visible()).toBe(true);
  });

  it('onBackdropClick no cierra cuando dismissableMask es false', () => {
    fixture.componentRef.setInput('dismissableMask', false);
    fixture.detectChanges();
    component.visible.set(true);

    component.onBackdropClick();

    expect(component.visible()).toBe(true);
  });

  it('onBackdropClick cierra cuando closable y dismissableMask son true', () => {
    component.visible.set(true);
    const closeSpy = vi.spyOn(component, 'close');

    component.onBackdropClick();

    expect(closeSpy).toHaveBeenCalled();
  });

  const escape = () => document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));

  it('una vista previa se cierra con un clic fuera y con Escape, como cualquier modal', () => {
    fixture.componentRef.setInput('variant', 'preview');
    component.visible.set(true);
    fixture.detectChanges();
    component.onBackdropClick();
    expect(component.visible()).toBe(false);
    component.visible.set(true);
    fixture.detectChanges();
    escape();
    expect(component.visible()).toBe(false);
  });

  it('Escape cierra solo el modal de arriba, no el de debajo', () => {
    component.visible.set(true);
    fixture.detectChanges();
    const above = TestBed.createComponent(SaModal);
    above.componentRef.setInput('variant', 'preview');
    above.componentInstance.visible.set(true);
    above.detectChanges();
    escape();
    expect([component.visible(), above.componentInstance.visible()]).toEqual([true, false]);
    above.detectChanges();
    escape();
    expect(component.visible()).toBe(false);
    above.destroy();
  });

  it('hostClasses incluye el modificador de vista previa y el styleClass de quien lo usa', () => {
    fixture.componentRef.setInput('variant', 'preview');
    fixture.componentRef.setInput('styleClass', 'admin-host');
    fixture.detectChanges();

    expect(component.hostClasses()).toBe('sa-modal sa-modal--preview admin-host');
  });
});
