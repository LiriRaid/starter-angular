import { TestBed } from '@angular/core/testing';
import { SaConversationCard } from './sa-conversation-card';

describe('SaConversationCard', () => {
  async function render(inputs: Record<string, unknown>) {
    const fixture = TestBed.createComponent(SaConversationCard);
    fixture.componentRef.setInput('name', 'Ana María López');
    for (const [key, value] of Object.entries(inputs)) fixture.componentRef.setInput(key, value);
    await fixture.whenStable();
    return fixture;
  }

  it('shows the contact, the preview with its prefix and the unread count', async () => {
    const fixture = await render({ preview: 'Hola, ¿tienen envío?', prefix: 'Tú', unread: 2, at: new Date().toISOString() });
    const card = fixture.nativeElement as HTMLElement;
    expect(card.querySelector('.conversation-name')?.textContent).toBe('Ana María López');
    expect(card.querySelector('.conversation-prefix')?.textContent).toBe('Tú:');
    expect(card.querySelector('.conversation-unread')?.textContent).toBe('2');
    expect(card.querySelector('.conversation-card')?.classList).toContain('is-unread');
  });

  it('marks the open conversation and tells when it is chosen', async () => {
    const fixture = await render({ active: true });
    let chosen = 0;
    fixture.componentInstance.choose.subscribe(() => chosen++);
    const button = (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('.conversation-card')!;
    expect(button.getAttribute('aria-current')).toBe('true');
    button.click();
    expect(chosen).toBe(1);
  });

  it('labels a mail apart from a chat', async () => {
    const fixture = await render({ channel: 'mail' });
    expect((fixture.nativeElement as HTMLElement).querySelector('.conversation-badge')?.getAttribute('aria-label')).toBe('Correo');
  });
});
