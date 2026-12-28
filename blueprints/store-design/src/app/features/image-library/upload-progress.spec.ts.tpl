import { TestBed } from '@angular/core/testing';

import { UploadProgress } from './upload-progress';

describe('UploadProgress', () => {
  it('fills the bar with the primary colour of the panel, as far as the upload has got', async () => {
    const fixture = TestBed.createComponent(UploadProgress);
    fixture.componentRef.setInput('done', 1);
    fixture.componentRef.setInput('total', 4);
    fixture.componentRef.setInput('step', 0.5);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const fill = element.querySelector<HTMLElement>('[role="progressbar"] > div')!;
    expect(element.querySelector('[data-percent]')?.textContent?.trim()).toBe('38%');
    expect(fill.style.width).toBe('38%');
    expect(fill.classList).toContain('bg-(--sa-primary-color)');
  });
});
