import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { Component, ComponentRef, signal } from '@angular/core';
import { ComponentDefaultsService } from '@core/component-defaults/component-defaults';
import { SaDrawer } from './sa-drawer';

// jsdom no trae `show` ni `close` del `<dialog>`; el `sa-drawer` los usa.
beforeAll(() => {
  HTMLDialogElement.prototype.show ??= function (this: HTMLDialogElement) {
    this.setAttribute('open', '');
  };
  HTMLDialogElement.prototype.close ??= function (this: HTMLDialogElement) {
    this.removeAttribute('open');
    this.dispatchEvent(new Event('close'));
  };
});

describe('SaDrawer', () => {
  let fixture: ComponentFixture<SaDrawer>;
  let component: SaDrawer;
  let ref: ComponentRef<SaDrawer>;

  beforeEach(async () => {
    TestBed.overrideComponent(SaDrawer, { set: { imports: [], template: '' } });

    await TestBed.configureTestingModule({
      imports: [SaDrawer],
    }).compileComponents();

    fixture = TestBed.createComponent(SaDrawer);
    component = fixture.componentInstance;
    ref = fixture.componentRef;
    fixture.detectChanges();
  });

  it('crea el componente con valores por defecto razonables', () => {
    expect(component).toBeTruthy();
    expect(component.visible()).toBe(false);
    expect(component.resolvedPosition()).toBe('left');
    expect(component.dismissible()).toBe(true);
    expect(component.closeOnEscape()).toBe(true);
    expect(component.closable()).toBe(true);
  });

  it('onDialogClose pone visible en false y emite onHide', () => {
    ref.setInput('visible', true);
    fixture.detectChanges();

    const spy = vi.spyOn(component.onHide, 'emit');
    component.onDialogClose();

    expect(component.visible()).toBe(false);
    expect(spy).toHaveBeenCalled();
  });

  it('cierra con Escape cuando closeOnEscape es true', () => {
    const spy = vi.spyOn(component, 'close');
    (
      component as unknown as { onDocumentKeydown: (event: KeyboardEvent) => void }
    ).onDocumentKeydown(new KeyboardEvent('keydown', { key: 'Escape' }));

    expect(spy).toHaveBeenCalled();
  });

  it('no cierra con Escape cuando closeOnEscape es false', () => {
    ref.setInput('closeOnEscape', false);
    fixture.detectChanges();

    const spy = vi.spyOn(component, 'close');
    (
      component as unknown as { onDocumentKeydown: (event: KeyboardEvent) => void }
    ).onDocumentKeydown(new KeyboardEvent('keydown', { key: 'Escape' }));

    expect(spy).not.toHaveBeenCalled();
  });
});

describe('SaDrawer contenido', () => {
  it('dibuja el panel donde está escrito en lugar de sobre toda la página', async () => {
    await TestBed.configureTestingModule({ imports: [SaDrawer] }).compileComponents();
    const fixture = TestBed.createComponent(SaDrawer);
    fixture.componentRef.setInput('contained', true);
    fixture.componentRef.setInput('visible', true);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    expect(element.querySelector('dialog')?.classList).toContain('sa-drawer--contained');
    expect(element.querySelector('.sa-drawer-backdrop')?.classList).toContain('is-contained');
    expect(element.querySelector('dialog')?.hasAttribute('aria-modal')).toBe(false);
  });

  it('dice a los lectores de pantalla que el resto de la página está fuera de alcance, cuando se le pide', async () => {
    await TestBed.configureTestingModule({ imports: [SaDrawer] }).compileComponents();
    const fixture = TestBed.createComponent(SaDrawer);
    fixture.componentRef.setInput('contained', true);
    fixture.componentRef.setInput('ariaModal', true);
    fixture.componentRef.setInput('visible', true);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('dialog')?.getAttribute('aria-modal')).toBe('true');
  });
});

@Component({
  selector: 'sa-drawer-spec-host',
  imports: [SaDrawer],
  template: `
    <sa-drawer
      [visible]="true"
      position="right"
      [ariaLabel]="label()"
      [width]="width()"
      [density]="density()"
      [flush]="flush()"
      [closeIcon]="closeIcon()"
      [closeLabel]="closeLabel()"
      styleClass="host-class"
    >
      <h2 drawer-header class="header-title">Título</h2>
      <p class="body">Contenido</p>
      @if (withFooter()) {
        <div drawer-footer class="footer-action">Guardar</div>
      }
    </sa-drawer>
  `,
})
class DrawerHost {
  readonly label = signal<string | null>('Filtros avanzados');
  readonly width = signal<string | null>('30rem');
  readonly withFooter = signal(true);
  readonly density = signal<'comfortable' | 'compact'>('comfortable');
  readonly flush = signal(false);
  readonly closeIcon = signal('X');
  readonly closeLabel = signal('Cerrar');
}

describe('SaDrawer · plantilla', () => {
  let fixture: ComponentFixture<DrawerHost>;
  /** El panel se monta en el contenedor de overlays (hijo de <body>), no dentro del host. */
  const dialog = () => document.querySelector('.cdk-overlay-container dialog') as HTMLDialogElement;

  beforeEach(async () => {
    // jsdom no implementa `<dialog>.show()`: el drawer lo llama en un rAF al abrirse.
    HTMLDialogElement.prototype.show ??= function (this: HTMLDialogElement) {
      this.setAttribute('open', '');
    };
    HTMLDialogElement.prototype.close ??= function (this: HTMLDialogElement) {
      this.removeAttribute('open');
    };

    await TestBed.configureTestingModule({ imports: [DrawerHost] }).compileComponents();
    fixture = TestBed.createComponent(DrawerHost);
    fixture.detectChanges();
  });

  it('el diálogo tiene nombre accesible cuando el consumidor lo pasa', () => {
    expect(dialog().getAttribute('aria-label')).toBe('Filtros avanzados');

    fixture.componentInstance.label.set(null);
    fixture.detectChanges();
    expect(dialog().hasAttribute('aria-label')).toBe(false);
  });

  it('el ancho se pasa por la variable --sa-drawer-width', () => {
    expect(dialog().style.getPropertyValue('--sa-drawer-width')).toBe('30rem');

    fixture.componentInstance.width.set(null);
    fixture.detectChanges();
    expect(dialog().style.getPropertyValue('--sa-drawer-width')).toBe('');
  });

  it('el contenido con [drawer-footer] va al pie, fuera del área con scroll', () => {
    const footer = dialog().querySelector('.sa-drawer-footer');
    expect(footer?.querySelector('.footer-action')?.textContent).toContain('Guardar');
    expect(
      dialog()
        .querySelector('.sa-drawer-content')
        ?.contains(footer as Node),
    ).toBe(false);
  });

  it('sin contenido de pie, el pie queda vacío para que el CSS lo oculte (:empty)', () => {
    fixture.componentInstance.withFooter.set(false);
    fixture.detectChanges();

    const footer = dialog().querySelector('.sa-drawer-footer') as HTMLElement;
    expect(footer.childElementCount).toBe(0);
    expect(footer.textContent?.trim()).toBe('');
  });

  it('se monta sobre toda la página: en el contenedor de overlays y no dentro del host', () => {
    expect(dialog()).toBeTruthy();
    expect(fixture.nativeElement.contains(dialog())).toBe(false);
    expect(document.querySelector('.cdk-overlay-container .sa-drawer-backdrop')).toBeTruthy();
  });

  it('cabecera, contenido y pie van en ese orden, cada uno en su zona', () => {
    const zones = Array.from(dialog().children).map((el) => el.className);
    expect(zones).toEqual(['sa-drawer-header', 'sa-drawer-content', 'sa-drawer-footer']);
    expect(dialog().querySelector('.sa-drawer-header .header-title')?.textContent).toContain(
      'Título',
    );
    expect(dialog().querySelector('.sa-drawer-content .body')?.textContent).toContain('Contenido');
  });

  it('el botón de cerrar va en la cabecera con el nombre accesible y el ícono pedidos', () => {
    const button = dialog().querySelector(
      '.sa-drawer-header .sa-drawer-close-button',
    ) as HTMLButtonElement;
    expect(button.getAttribute('aria-label')).toBe('Cerrar');
    expect(button.querySelector('svg.lucide-x')).toBeTruthy();

    fixture.componentInstance.closeLabel.set('Volver');
    fixture.componentInstance.closeIcon.set('ChevronRight');
    fixture.detectChanges();
    expect(button.getAttribute('aria-label')).toBe('Volver');
    expect(button.querySelector('svg.lucide-chevron-right')).toBeTruthy();
  });

  it('density y flush se reflejan como clases del panel, junto con styleClass', () => {
    expect(dialog().classList.contains('sa-drawer--compact')).toBe(false);
    expect(dialog().classList.contains('sa-drawer--flush')).toBe(false);
    expect(dialog().classList.contains('host-class')).toBe(true);

    fixture.componentInstance.density.set('compact');
    fixture.componentInstance.flush.set(true);
    fixture.detectChanges();
    expect(dialog().classList.contains('sa-drawer--compact')).toBe(true);
    expect(dialog().classList.contains('sa-drawer--flush')).toBe(true);
    expect(dialog().classList.contains('sa-drawer-right')).toBe(true);
  });
});

describe('valor por defecto de SaDrawer en la aplicación', () => {
  let fixture: ComponentFixture<SaDrawer>;
  let component: SaDrawer;
  let defaults: ComponentDefaultsService;

  beforeEach(async () => {
    TestBed.overrideComponent(SaDrawer, { set: { imports: [], template: '' } });
    await TestBed.configureTestingModule({ imports: [SaDrawer] }).compileComponents();
    defaults = TestBed.inject(ComponentDefaultsService);
    fixture = TestBed.createComponent(SaDrawer);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('se abre a la izquierda y holgado, como siempre, mientras no haya valor por defecto', () => {
    expect(component.resolvedPosition()).toBe('left');
    expect(component.resolvedDensity()).toBe('comfortable');
  });

  it('toma la posición y la densidad por defecto, y gana lo que dice el drawer', () => {
    defaults.set({ drawer: { position: 'right', density: 'compact' } });
    expect(component.resolvedPosition()).toBe('right');
    expect(component.resolvedDensity()).toBe('compact');
    fixture.componentRef.setInput('position', 'top');
    fixture.componentRef.setInput('density', 'comfortable');
    fixture.detectChanges();
    expect(component.resolvedPosition()).toBe('top');
    expect(component.resolvedDensity()).toBe('comfortable');
  });
});
