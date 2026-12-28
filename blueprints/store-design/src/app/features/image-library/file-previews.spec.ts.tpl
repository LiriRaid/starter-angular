import { TestBed } from '@angular/core/testing';

import { FilePreviews } from './file-previews';
import { UploadProgress } from './upload-progress';

describe('FilePreviews', () => {
  it('shows each chosen photo and lets go of its address when the choice changes', async () => {
    let made = 0;
    const create = vi.fn(() => `blob:${++made}`);
    const revoke = vi.fn();
    const original = { create: URL.createObjectURL, revoke: URL.revokeObjectURL };
    URL.createObjectURL = create;
    URL.revokeObjectURL = revoke;
    try {
      const fixture = TestBed.createComponent(FilePreviews);
      fixture.componentRef.setInput('files', [new File(['x'], 'a.png'), new File(['x'], 'b.png')]);
      await fixture.whenStable();
      expect(Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('img')).map((image) => image.alt)).toEqual(['a.png', 'b.png']);
      fixture.componentRef.setInput('files', []);
      await fixture.whenStable();
      expect(revoke.mock.calls).toEqual([['blob:1'], ['blob:2']]);
      expect((fixture.nativeElement as HTMLElement).querySelector('img')).toBeNull();
    } finally {
      URL.createObjectURL = original.create;
      URL.revokeObjectURL = original.revoke;
    }
  });
});

describe('FilePreviews with photos that can be taken out', () => {
  it('puts a button on each one that says which to take out', async () => {
    const original = { create: URL.createObjectURL, revoke: URL.revokeObjectURL };
    let made = 0;
    URL.createObjectURL = () => `blob:${++made}`;
    URL.revokeObjectURL = vi.fn();
    try {
      const files = [new File(['x'], 'a.png'), new File(['x'], 'b.png')];
      const fixture = TestBed.createComponent(FilePreviews);
      fixture.componentRef.setInput('files', files);
      fixture.componentRef.setInput('removable', true);
      const gone: File[] = [];
      fixture.componentInstance.removed.subscribe((file) => gone.push(file));
      await fixture.whenStable();
      const remove = (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('button[aria-label="Quitar b.png"]')!;
    // El botón reutilizable del panel, no uno suelto.
    expect(remove.closest('sa-button')).not.toBeNull();
    remove.click();
      expect(gone).toEqual([files[1]]);
      // Añadir otra no vuelve a crear las direcciones de las que ya estaban.
      fixture.componentRef.setInput('files', [...files, new File(['x'], 'c.png')]);
      await fixture.whenStable();
      expect(made).toBe(3);
    } finally {
      URL.createObjectURL = original.create;
      URL.revokeObjectURL = original.revoke;
    }
  });
});

describe('UploadProgress', () => {
  it('counts the finished files and the part done of the current one', async () => {
    const fixture = TestBed.createComponent(UploadProgress);
    fixture.componentRef.setInput('done', 0);
    fixture.componentRef.setInput('total', 1);
    fixture.componentRef.setInput('step', 0.7);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('[data-percent]')?.textContent).toBe('70%');
    expect(element.querySelector('[role="progressbar"]')?.getAttribute('aria-valuenow')).toBe('70');
    fixture.componentRef.setInput('done', 1);
    fixture.componentRef.setInput('step', 0);
    await fixture.whenStable();
    expect(element.querySelector('[data-percent]')?.textContent).toBe('100%');
  });
});
