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

  it('muestra el contacto, la vista previa con su prefijo y el número de no leídos', async () => {
    const fixture = await render({ preview: 'Hola, ¿tienen envío?', prefix: 'Tú', unread: 2, at: new Date().toISOString() });
    const card = fixture.nativeElement as HTMLElement;
    expect(card.querySelector('.conversation-name')?.textContent).toBe('Ana María López');
    expect(card.querySelector('.conversation-prefix')?.textContent).toBe('Tú:');
    expect(card.querySelector('.conversation-unread')?.textContent).toBe('2');
    expect(card.querySelector('.conversation-card')?.classList).toContain('is-unread');
  });

  it('marca la conversación abierta y avisa cuando se elige', async () => {
    const fixture = await render({ active: true });
    let chosen = 0;
    fixture.componentInstance.choose.subscribe(() => chosen++);
    const button = (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('.conversation-card')!;
    expect(button.getAttribute('aria-current')).toBe('true');
    button.click();
    expect(chosen).toBe(1);
  });

  it('etiqueta un correo aparte de un chat', async () => {
    const fixture = await render({ channel: 'mail' });
    expect((fixture.nativeElement as HTMLElement).querySelector('.conversation-badge')?.getAttribute('aria-label')).toBe('Correo');
  });
});
