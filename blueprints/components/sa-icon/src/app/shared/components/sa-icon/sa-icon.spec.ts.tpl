import { ComponentFixture, TestBed } from '@angular/core/testing';
import { SaIconsSVG } from '@core/common/icons/sa-icons';
import { SaIcon } from './sa-icon';

describe('SaIcon', () => {
  let fixture: ComponentFixture<SaIcon>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SaIcon],
    }).compileComponents();
  });

  it('dibuja un svg de Lucide cuando el nombre del icono está en el registro', () => {
    fixture = TestBed.createComponent(SaIcon);
    fixture.componentRef.setInput('name', 'Home');
    fixture.detectChanges();

    const iconElement = fixture.nativeElement.querySelector('svg');

    expect(iconElement).not.toBeNull();
    expect(iconElement.getAttribute('width')).toBe('20');
  });

  it('dibuja una sola referencia a imagen SVG cuando el nombre corresponde a un recurso local de color', () => {
    SaIconsSVG.push({ name: 'Demo', url: 'assets/svg/demo.svg', colored: true });
    fixture = TestBed.createComponent(SaIcon);
    fixture.componentRef.setInput('name', 'Demo');
    fixture.detectChanges();

    const imageElement = fixture.nativeElement.querySelector('image');
    const htmlImageElement = fixture.nativeElement.querySelector('img');

    expect(imageElement).not.toBeNull();
    expect(imageElement.getAttribute('href')).toContain('assets/svg/demo.svg');
    expect(htmlImageElement).toBeNull();
    SaIconsSVG.pop();
  });

  describe('fill', () => {
    const render = (inputs: Record<string, unknown>): SVGElement => {
      fixture = TestBed.createComponent(SaIcon);
      fixture.componentRef.setInput('name', 'Star');
      for (const [name, value] of Object.entries(inputs))
        fixture.componentRef.setInput(name, value);
      fixture.detectChanges();
      return fixture.nativeElement.querySelector('svg');
    };

    it('deja vacío el interior del icono por defecto, así es solo un trazo', () => {
      expect(render({}).style.fill).toBe('');
    });

    it('rellena el icono con el color de su trazo cuando está relleno', () => {
      expect(render({ filled: true }).style.fill.toLowerCase()).toBe('currentcolor');
    });

    it('lo rellena con un color propio, aparte del trazo, cuando tiene fillColor', () => {
      const svg = render({ color: 'red', fillColor: 'gold' });
      expect(svg.style.fill).toBe('gold');
      expect(fixture.nativeElement.style.color).toBe('red');
    });

    it('deja que fillColor gane a filled', () => {
      expect(render({ filled: true, fillColor: 'gold' }).style.fill).toBe('gold');
    });
  });
});
