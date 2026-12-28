import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { SaImageUpload } from './sa-image-upload';

describe('SaImageUpload', () => {
  let fixture: ComponentFixture<SaImageUpload>;
  const button = (): HTMLButtonElement => fixture.nativeElement.querySelector('button');
  const fileInput = (): HTMLInputElement =>
    fixture.nativeElement.querySelector('input[type="file"]');

  beforeEach(async () => {
    fixture = TestBed.createComponent(SaImageUpload);
    await fixture.whenStable();
  });

  it('abre el selector de archivos desde el propio cuadro, con o sin imagen', async () => {
    const opened = vi.spyOn(fileInput(), 'click');
    button().click();
    fixture.componentRef.setInput('imageUrl', '/fotos/a.webp');
    await fixture.whenStable();
    button().click();
    expect(opened).toHaveBeenCalledTimes(2);
    expect(fixture.nativeElement.querySelector('img').getAttribute('src')).toBe('/fotos/a.webp');
  });

  it('dice en su nombre si sube o cambia la imagen', async () => {
    fixture.componentRef.setInput('label', 'logo');
    await fixture.whenStable();
    expect(button().getAttribute('aria-label')).toBe('Subir logo');
    fixture.componentRef.setInput('imageUrl', '/logo.svg');
    await fixture.whenStable();
    expect(button().getAttribute('aria-label')).toBe('Cambiar logo');
  });

  it('entrega el archivo elegido y vacía el campo, para poder elegir el mismo otra vez', () => {
    const chosen: File[] = [];
    fixture.componentInstance.fileSelected.subscribe((file) => chosen.push(file));
    const file = new File(['x'], 'foto.png', { type: 'image/png' });
    const target = { files: [file], value: 'foto.png' };
    fixture.componentInstance.onFileInputChange({ target } as unknown as Event);
    fixture.componentInstance.onFileInputChange({
      target: { files: [], value: '' },
    } as unknown as Event);
    expect(chosen).toEqual([file]);
    expect(target.value).toBe('');
  });

  it('no hace nada mientras sube, sin perder el foco, ni cuando está deshabilitado', async () => {
    const opened = vi.spyOn(fileInput(), 'click');
    document.body.append(fixture.nativeElement);
    button().focus();
    fixture.componentRef.setInput('loading', true);
    await fixture.whenStable();
    button().click();
    expect(opened).not.toHaveBeenCalled();
    expect(button().disabled).toBe(false);
    expect(document.activeElement).toBe(button());
    expect(button().getAttribute('aria-busy')).toBe('true');
    expect(button().getAttribute('aria-disabled')).toBe('true');
    fixture.componentRef.setInput('loading', false);
    fixture.componentRef.setInput('disabled', true);
    await fixture.whenStable();
    expect(button().disabled).toBe(true);
  });
});
