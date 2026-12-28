import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { SaContactPanel, type ContactOrder } from './sa-contact-panel';

const ORDERS: readonly ContactOrder[] = [
  { id: 'a', number: 12, status: 'approved', total: 40 },
  { id: 'b', number: 11, status: 'pending', total: 15 },
];

describe('SaContactPanel', () => {
  async function render(inputs: Record<string, unknown> = {}) {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(SaContactPanel);
    fixture.componentRef.setInput('name', 'Ana López');
    fixture.componentRef.setInput('email', 'ana@example.com');
    for (const [key, value] of Object.entries(inputs)) fixture.componentRef.setInput(key, value);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  }

  it('names each order with its state and adds up only the approved ones', async () => {
    const panel = await render({ orders: ORDERS });
    const chips = Array.from(panel.querySelectorAll('.contact-order-chip:not(.is-current)'), (chip) => chip.textContent!.trim());
    expect(chips).toHaveLength(2);
    expect(panel.textContent).toContain('Comprado y aprobado:');
    expect(panel.textContent).toContain('40');
  });

  it('links each order to the orders screen', async () => {
    const panel = await render({ orders: ORDERS });
    expect(panel.querySelector('a.contact-order')?.getAttribute('href')).toContain('/orders');
  });
});
