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

  it('names each order state with the labels it is given, and adds up only the approved ones', async () => {
    const panel = await render({
      orders: ORDERS,
      orderStatusLabels: { approved: 'Aprobado', pending: 'Pendiente' },
      formatPrice: (amount: number) => `$${amount}`,
    });
    const chips = Array.from(panel.querySelectorAll('.contact-order-chip:not(.is-current)')).map((chip) => chip.textContent);
    expect(chips).toEqual(['Aprobado', 'Pendiente']);
    expect(panel.textContent).toContain('Comprado y aprobado: $40');
  });

  it('shows the key of a state without a label', async () => {
    const panel = await render({ orders: [{ id: 'c', number: 3, status: 'shipped', total: 9 }] });
    expect(panel.querySelector('.contact-order-chip[data-status="shipped"]')?.textContent).toBe('shipped');
  });

  it('links each order to the orders page it is told', async () => {
    const panel = await render({ orders: ORDERS, ordersLink: '/pedidos' });
    expect(panel.querySelector('a.contact-order')?.getAttribute('href')).toContain('/pedidos');
  });
});
