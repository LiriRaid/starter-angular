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

  it('opens the file picker from the square itself, with or without an image', async () => {
    const opened = vi.spyOn(fileInput(), 'click');
    button().click();
    fixture.componentRef.setInput('imageUrl', '/fotos/a.webp');
    await fixture.whenStable();
    button().click();
    expect(opened).toHaveBeenCalledTimes(2);
    expect(fixture.nativeElement.querySelector('img').getAttribute('src')).toBe('/fotos/a.webp');
  });

  it('says in its name whether it uploads or changes the image', async () => {
    fixture.componentRef.setInput('label', 'logo');
    await fixture.whenStable();
    expect(button().getAttribute('aria-label')).toBe('Subir logo');
    fixture.componentRef.setInput('imageUrl', '/logo.svg');
    await fixture.whenStable();
    expect(button().getAttribute('aria-label')).toBe('Cambiar logo');
  });

  it('gives the chosen file and empties the field, so the same file can be chosen again', () => {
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

  it('does nothing while it uploads, without losing the focus, nor when it is disabled', async () => {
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
