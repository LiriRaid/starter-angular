import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { MediaDecisionService } from '@shared/media-library/media-decision.service';
import { uploaded } from '@shared/media-library/media-uploader.testing';
import { MediaDecisionDialog } from './media-decision-dialog';

describe('MediaDecisionDialog', () => {
  let fixture: ComponentFixture<MediaDecisionDialog>;
  let service: MediaDecisionService;
  const button = (label: string): HTMLButtonElement | undefined =>
    Array.from(document.querySelectorAll<HTMLButtonElement>('button')).find((candidate) => candidate.textContent?.trim() === label);
  const dialog = (): string => document.querySelector('[role="dialog"]')?.textContent ?? '';

  /** Abre la pregunta y espera a que se pinte; la respuesta se espera aparte, porque llega cuando alguien pulsa un botón. */
  const ask = async (kind: 'exists' | 'name_conflict'): Promise<{ answer: Promise<boolean> }> => {
    const answer = service.ask({ kind, asset: { ...uploaded('https://cdn.test/logo.webp').asset, name: 'logo' } });
    fixture.detectChanges();
    await fixture.whenStable();
    return { answer };
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [MediaDecisionDialog] }).compileComponents();
    fixture = TestBed.createComponent(MediaDecisionDialog);
    service = TestBed.inject(MediaDecisionService);
    document.body.appendChild(fixture.nativeElement as HTMLElement);
    await fixture.whenStable();
  });
  afterEach(() => fixture.destroy());

  it('no muestra nada mientras no haya nada que decidir', () => {
    expect(document.querySelector('[role="dialog"]')).toBeNull();
  });

  it('dice que la imagen ya está en la biblioteca y ofrece usarla o cancelar', async () => {
    const { answer } = await ask('exists');
    expect(dialog()).toContain('Esta imagen ya está en la biblioteca');
    expect(button('Reemplazar')).toBeUndefined();
    button('Usar la existente')?.click();
    await expect(answer).resolves.toBe(true);
    expect(service.pending()).toBeNull();
    // La ventana se va con su animación de salida.
    await vi.waitFor(() => expect(document.querySelector('[role="dialog"]')).toBeNull(), { timeout: 3000 });
  });

  it('dice que el nombre está ocupado y ofrece reemplazarla o cancelar', async () => {
    const { answer } = await ask('name_conflict');
    expect(dialog()).toContain('Ya existe una imagen llamada');
    expect(dialog()).toContain('logo');
    expect(button('Usar la existente')).toBeUndefined();
    button('Reemplazar')?.click();
    await expect(answer).resolves.toBe(true);
  });

  it('responde que no cuando la persona cancela', async () => {
    const { answer } = await ask('name_conflict');
    button('Cancelar')?.click();
    await expect(answer).resolves.toBe(false);
  });
});
