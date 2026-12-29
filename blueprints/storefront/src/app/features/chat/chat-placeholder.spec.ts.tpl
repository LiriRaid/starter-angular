import { TestBed } from '@angular/core/testing';

import { StorefrontService } from '@shared/storefront/storefront.service';
import { sanitizeStoreDocument } from '@shared/storefront/store-document';
import { ChatPlaceholder } from './chat-placeholder';

describe('ChatPlaceholder', () => {
  const theme = sanitizeStoreDocument({}).storeDesign.theme;
  const render = async (visible: boolean) => {
    const sections = [{ id: 'chat', type: 'chat', visible, settings: {} }];
    TestBed.configureTestingModule({ imports: [ChatPlaceholder], providers: [{ provide: StorefrontService, useValue: { design: () => ({ sections }), look: () => ({ theme, mode: 'light', palette: { primary: [], surface: [] } }) } }] });
    const fixture = TestBed.createComponent(ChatPlaceholder);
    await fixture.whenStable();
    return fixture;
  };

  it('muestra el botón del chat de inmediato y avisa cuando se pulsa', async () => {
    const fixture = await render(true);
    const pressed = vi.fn();
    fixture.componentInstance.pressed.subscribe(pressed);
    (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('button[aria-label="Abrir el chat"]')!.click();
    expect(pressed).toHaveBeenCalled();
  });

  it('se dibuja con los colores de ambos modos, listo para el que tenga el visitante', async () => {
    const fixture = await render(true);
    const chat = (fixture.nativeElement as HTMLElement).querySelector<HTMLElement>('.chat')!;
    expect(chat.style.getPropertyValue('--store-bg')).toBe('');
    expect(chat.style.getPropertyValue('--light-store-bg')).not.toBe('');
    expect(chat.style.getPropertyValue('--dark-store-bg')).not.toBe('');
  });

  it('no muestra nada cuando la sección del chat está apagada', async () => {
    const fixture = await render(false);
    expect((fixture.nativeElement as HTMLElement).querySelector('button')).toBeNull();
  });
});
