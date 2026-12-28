import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';

import { SaButton } from '@shared/components';
import { StoreCartPanel } from './store-cart-panel';
import { StoreSignIn } from './store-sign-in';

describe('Store account and cart buttons', () => {
  const create = (sentTo = '') => {
    const fixture = TestBed.createComponent(StoreSignIn);
    fixture.componentRef.setInput('sentTo', sentTo);
    fixture.detectChanges();
    return fixture;
  };

  const buttons = (element: HTMLElement) => Array.from(element.querySelectorAll('sa-button button'));

  it('fills the card with the Google button and the code button, each with its logo', () => {
    const fixture = create();
    const element = fixture.nativeElement as HTMLElement;
    const [google, code] = buttons(element);

    expect(buttons(element).every((button) => button.classList.contains('w-full'))).toBe(true);
    expect(google.querySelector('img[src="/assets/svg/google.svg"]')).not.toBeNull();
    const sent = fixture.debugElement.queryAll(By.directive(SaButton))[1].componentInstance as SaButton;
    expect(sent.icon()).toBe('Mail');
    expect(code.textContent).toContain('Enviarme un código');
  });

  it('keeps the same shape on the step that asks for the code', () => {
    const element = create('ana@example.test').nativeElement as HTMLElement;

    expect(buttons(element)).toHaveLength(2);
    expect(buttons(element).every((button) => button.classList.contains('w-full'))).toBe(true);
  });

  it('fills the cart with its continue button', () => {
    const fixture = TestBed.createComponent(StoreCartPanel);
    fixture.componentRef.setInput('empty', false);
    fixture.detectChanges();

    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('.store-cart-footer sa-button button')!.classList).toContain('w-full');
  });
});
