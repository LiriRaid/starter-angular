import { ComponentFixture, TestBed } from '@angular/core/testing';

import { SaModal } from './sa-modal';

describe('SaModal · arrastre', () => {
  let fixture: ComponentFixture<SaModal>;
  const panel = () => document.querySelector('.cdk-overlay-container .sa-modal') as HTMLElement;
  const header = () => panel().querySelector('.sa-modal-header') as HTMLElement;
  const press = (target: HTMLElement) =>
    target.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, clientX: 10, clientY: 10 }));

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [SaModal] }).compileComponents();
    fixture = TestBed.createComponent(SaModal);
    fixture.componentRef.setInput('title', 'Título');
    fixture.componentRef.setInput('visible', true);
    fixture.detectChanges();
    fixture.detectChanges();
  });

  afterEach(() => {
    document.dispatchEvent(new MouseEvent('mouseup'));
  });

  it('por defecto se arrastra desde el encabezado, como siempre', () => {
    expect(fixture.componentInstance.draggable()).toBe(true);

    press(header());

    expect(panel().style.position).toBe('fixed');
  });

  it('con draggable apagado el encabezado no mueve el panel y este conserva su centrado', () => {
    fixture.componentRef.setInput('draggable', false);
    fixture.detectChanges();

    press(header());

    expect(panel().style.position).toBe('');
    expect(panel().style.margin).toBe('');
    expect(panel().classList.contains('sa-modal--fixed')).toBe(true);
  });

  it('con draggable apagado el botón de cerrar y el resize siguen funcionando', () => {
    fixture.componentRef.setInput('draggable', false);
    fixture.detectChanges();

    expect(panel().querySelector('.sa-modal-resize-handle')).not.toBeNull();
    expect(header().querySelector('sa-button')).not.toBeNull();
  });

  it('con resizable apagado no hay tirador de tamaño y el panel no se despega del centro', () => {
    fixture.componentRef.setInput('draggable', false);
    fixture.componentRef.setInput('resizable', false);
    fixture.detectChanges();

    expect(panel().querySelector('.sa-modal-resize-handle')).toBeNull();
    expect(header().querySelector('sa-button')).not.toBeNull();
    fixture.componentInstance.onResizeMouseDown(new MouseEvent('mousedown'));
    expect(panel().style.position).toBe('');
  });

  it('con draggable encendido el panel conserva su tirador de tamaño', () => {
    expect(panel().querySelector('.sa-modal-resize-handle')).not.toBeNull();
  });
});
