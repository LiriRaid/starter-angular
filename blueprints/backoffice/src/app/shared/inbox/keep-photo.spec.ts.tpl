import { keepPhoto } from './keep-photo';

describe('keepPhoto', () => {
  it('keeps the first link of a photo while it lasts, and takes another one later', () => {
    vi.useFakeTimers();
    expect(keepPhoto({ photo: 'https://files.test/a/avatar?token=1' }).photo).toContain('token=1');
    expect(keepPhoto({ photo: 'https://files.test/a/avatar?token=2' }).photo).toContain('token=1');
    expect(keepPhoto({ photo: 'https://files.test/b/avatar?token=3' }).photo).toContain('token=3');
    vi.advanceTimersByTime(51 * 60 * 1000);
    expect(keepPhoto({ photo: 'https://files.test/a/avatar?token=4' }).photo).toContain('token=4');
    expect(keepPhoto({ photo: null }).photo).toBeNull();
    vi.useRealTimers();
  });
});
