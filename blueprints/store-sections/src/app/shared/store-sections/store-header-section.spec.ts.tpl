import { TestBed } from '@angular/core/testing';

import { createSection } from '@core/store-design/store-design';
import { StoreHeaderSection } from './store-header-section';

describe('StoreHeaderSection', () => {
  it('keeps the input open through the focusout caused by replacing the collapsed button', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();

    const search = fixture.nativeElement.querySelector('sa-search') as HTMLElement;
    const button = search.querySelector('button') as HTMLButtonElement;
    button.click();
    await fixture.whenStable();

    search.dispatchEvent(new FocusEvent('focusout', { bubbles: true, relatedTarget: null }));
    fixture.detectChanges();

    expect(fixture.componentInstance['searchOpen']()).toBe(true);

    search.dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
    search.dispatchEvent(new FocusEvent('focusout', { bubbles: true, relatedTarget: document.body }));
    fixture.detectChanges();

    expect(fixture.componentInstance['searchOpen']()).toBe(false);
    fixture.destroy();
  });
});
