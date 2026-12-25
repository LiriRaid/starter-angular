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

  it('scrolls __PREFIX__-root when it is the container that scrolls', () => {
    root.style.overflowY = 'auto';
    scrollStoreToTop(document, 'smooth');
    expect(root.scrollTo).toHaveBeenCalledWith({ top: 0, behavior: 'smooth' });
    expect(windowScroll).not.toHaveBeenCalled();
  });

  it('scrolls the window on touch screens, where the page itself scrolls', () => {
    scrollStoreToTop(document);
    expect(windowScroll).toHaveBeenCalledWith({ top: 0, behavior: 'auto' });
    expect(root.scrollTo).not.toHaveBeenCalled();
  });

  it('does nothing without a window, as on the server', () => {
    const noWindow = { defaultView: null, querySelector: () => null } as unknown as Document;
    expect(() => scrollStoreToTop(noWindow)).not.toThrow();
  });
});
