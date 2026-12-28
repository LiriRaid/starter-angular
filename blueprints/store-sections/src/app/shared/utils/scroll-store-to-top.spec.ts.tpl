import { scrollStoreToTop } from './scroll-store-to-top';

describe('scrollStoreToTop', () => {
  let root: HTMLElement;
  let windowScroll: ReturnType<typeof vi.spyOn>;

  beforeEach(() => {
    root = document.createElement('__PREFIX__-root');
    document.body.appendChild(root);
    root.scrollTo = vi.fn() as unknown as typeof root.scrollTo;
    windowScroll = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
  });

  afterEach(() => {
    root.remove();
    vi.restoreAllMocks();
  });

  it('desplaza __PREFIX__-root cuando es el contenedor que se desplaza', () => {
    root.style.overflowY = 'auto';
    scrollStoreToTop(document, 'smooth');
    expect(root.scrollTo).toHaveBeenCalledWith({ top: 0, behavior: 'smooth' });
    expect(windowScroll).not.toHaveBeenCalled();
  });

  it('desplaza la ventana en pantallas táctiles, donde se desplaza la propia página', () => {
    scrollStoreToTop(document);
    expect(windowScroll).toHaveBeenCalledWith({ top: 0, behavior: 'auto' });
    expect(root.scrollTo).not.toHaveBeenCalled();
  });

  it('no hace nada sin ventana, como en el servidor', () => {
    const noWindow = { defaultView: null, querySelector: () => null } as unknown as Document;
    expect(() => scrollStoreToTop(noWindow)).not.toThrow();
  });
});
