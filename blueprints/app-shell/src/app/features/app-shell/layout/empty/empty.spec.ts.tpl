import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { Empty } from './empty';

describe('Empty', () => {
  let fixture: ComponentFixture<Empty>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Empty],
      providers: [provideRouter([])],
    }).compileComponents();

    fixture = TestBed.createComponent(Empty);
    fixture.detectChanges();
  });

  it('dibuja un router outlet para las páginas sin la disposición', () => {
    expect(fixture.nativeElement.querySelector('router-outlet')).not.toBeNull();
  });
});
