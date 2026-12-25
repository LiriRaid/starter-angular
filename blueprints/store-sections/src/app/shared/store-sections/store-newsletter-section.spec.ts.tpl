import { TestBed } from '@angular/core/testing';

import { createSection } from '@shared/store-design/store-design';
import { StoreNewsletterSection } from './store-newsletter-section';
import { STORE_NEWSLETTER } from './store-newsletter';

describe('StoreNewsletterSection', () => {
  const submit = async (subscribe: (email: string) => Promise<void>): Promise<{ element: HTMLElement; input: HTMLInputElement }> => {
    TestBed.configureTestingModule({ imports: [StoreNewsletterSection], providers: [{ provide: STORE_NEWSLETTER, useValue: subscribe }] });
    const fixture = TestBed.createComponent(StoreNewsletterSection);
    fixture.componentRef.setInput('section', createSection('footer', 'f'));
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const input = element.querySelector<HTMLInputElement>('sa-input input')!;
    input.value = 'reader@example.com';
    input.dispatchEvent(new Event('input', { bubbles: true }));
    fixture.detectChanges();
    element.querySelector<HTMLButtonElement>('sa-button button')!.click();
    await fixture.whenStable();
    return { element, input };
  };

  it('saves the address through the store and says so, leaving the field empty', async () => {
    const save = vi.fn(async () => undefined);
    const { element, input } = await submit(save);
    expect(save).toHaveBeenCalledWith('reader@example.com');
    expect(element.querySelector('[role="status"]')?.textContent).toContain('Te suscribiste');
    expect(input.value).toBe('');
  });

  it('says when the address could not be saved, keeping what was written', async () => {
    const { element, input } = await submit(() => Promise.reject(new Error('offline')));
    expect(element.querySelector('[role="status"]')?.textContent).toContain('No pudimos');
    expect(input.value).toBe('reader@example.com');
  });

  it('uses an email input and emits only valid addresses from its submit button', async () => {
    await TestBed.configureTestingModule({ imports: [StoreNewsletterSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreNewsletterSection);
    fixture.componentRef.setInput('section', createSection('footer', 'newsletter'));
    await fixture.whenStable();

    const element = fixture.nativeElement as HTMLElement;
    const input = element.querySelector<HTMLInputElement>('sa-input input');
    const button = element.querySelector<HTMLButtonElement>('sa-button button');
    expect(element.querySelector('sa-input')).not.toBeNull();
    expect(element.querySelector('sa-button')).not.toBeNull();
    expect(input?.type).toBe('email');
    expect(input?.autocomplete).toBe('email');
    expect(element.querySelector('label')?.textContent).not.toContain('*');
    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toContain('--app-control-surface-border: var(--store-border)');
    expect(styles).toContain(
      '--app-control-focus-ring: color-mix(in srgb, var(--store-control-border) 60%, transparent)',
    );

    const addresses: string[] = [];
    fixture.componentInstance.subscribe.subscribe((address) => addresses.push(address));
    if (!input || !button) throw new Error('The newsletter controls were not rendered.');

    button.click();
    fixture.detectChanges();
    expect(addresses).toEqual([]);
    expect(element.textContent).not.toContain('es requerido');

    input.value = 'not-an-email';
    input.dispatchEvent(new Event('input', { bubbles: true }));
    fixture.detectChanges();
    button.click();
    expect(addresses).toEqual([]);

    input.value = '  reader@example.com  ';
    input.dispatchEvent(new Event('input', { bubbles: true }));
    fixture.detectChanges();
    button.click();
    expect(addresses).toEqual(['reader@example.com']);
    fixture.destroy();
  });
});
