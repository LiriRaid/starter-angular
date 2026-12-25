import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { StripScroller } from './strip-scroller';

@Component({
  imports: [StripScroller],
  template: `
    <button id="previous" [disabled]="row.atStart()" (click)="row.move(-1)"></button>
    <div saStripScroller #row="saStripScroller"></div>
    <button id="next" [disabled]="row.atEnd()" (click)="row.move(1)"></button>
  `,
})
class Host {}

describe('StripScroller', () => {
  it('turns each arrow off at its end and moves the row almost a screen at a time', async () => {
    await TestBed.configureTestingModule({ imports: [Host] }).compileComponents();
    const fixture = TestBed.createComponent(Host);
    const element = fixture.nativeElement as HTMLElement;
    const row = element.querySelector('[saStripScroller]') as HTMLElement;
    const scrollBy = vi.fn();
    Object.assign(row, { scrollBy });
    const disabled = (): boolean[] =>
      ['#previous', '#next'].map((id) => (element.querySelector(id) as HTMLButtonElement).disabled);
    const place = async (scrollLeft: number): Promise<void> => {
      for (const [key, value] of Object.entries({
        scrollLeft,
        clientWidth: 400,
        scrollWidth: 1000,
      }))
        Object.defineProperty(row, key, { configurable: true, value });
      row.dispatchEvent(new Event('scroll'));
      await fixture.whenStable();
    };

    await place(0);
    expect(disabled()).toEqual([true, false]);
    (element.querySelector('#next') as HTMLButtonElement).click();
    expect(scrollBy).toHaveBeenCalledWith(expect.objectContaining({ left: 320 }));
    await place(300);
    expect(disabled()).toEqual([false, false]);
    (element.querySelector('#previous') as HTMLButtonElement).click();
    expect(scrollBy).toHaveBeenLastCalledWith(expect.objectContaining({ left: -320 }));
    await place(600);
    expect(disabled()).toEqual([false, true]);
  });
});
