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

  it('shows the chat button right away and tells when it is pressed', async () => {
    const fixture = await render(true);
    const pressed = vi.fn();
    fixture.componentInstance.pressed.subscribe(pressed);
    (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('button[aria-label="Abrir el chat"]')!.click();
    expect(pressed).toHaveBeenCalled();
  });

  it('is drawn with the colours of both modes, ready for whichever the visitor has', async () => {
    const fixture = await render(true);
    const chat = (fixture.nativeElement as HTMLElement).querySelector<HTMLElement>('.chat')!;
    expect(chat.style.getPropertyValue('--store-bg')).toBe('');
    expect(chat.style.getPropertyValue('--light-store-bg')).not.toBe('');
    expect(chat.style.getPropertyValue('--dark-store-bg')).not.toBe('');
  });

  it('shows nothing when the chat section is off', async () => {
    const fixture = await render(false);
    expect((fixture.nativeElement as HTMLElement).querySelector('button')).toBeNull();
  });
});
