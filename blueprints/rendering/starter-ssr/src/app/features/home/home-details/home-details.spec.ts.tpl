import { TestBed } from '@angular/core/testing';
import { HomeDetails } from './home-details';

describe('HomeDetails', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [HomeDetails],
    }).compileComponents();
  });

  it('cuenta los clics', async () => {
    const fixture = TestBed.createComponent(HomeDetails);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const button = element.querySelector('button') as HTMLButtonElement;
    expect(button.textContent).toContain('Pulsado 0 veces');

    button.click();
    await fixture.whenStable();
    expect(button.textContent).toContain('Pulsado 1 veces');
  });
});
