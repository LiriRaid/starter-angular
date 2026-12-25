import { uploadImages } from './media-batch';
import type { MediaAsset, MediaUploadResult, MediaUploadStatus, MediaUploader } from '@shared/media-library/media-uploader';

const asset = (name: string): MediaAsset => ({
  id: name, bucket: 'site-images', folder: 'home', path: `home/${name}.webp`, name, mimeType: 'image/webp', bytes: 4,
  createdAt: '2026-12-21T00:00:00Z', url: `https://cdn.test/${name}.webp`,
});

const file = (name: string): File => new File(['x'], `${name}.png`, { type: 'image/png' });
const ready = async (blob: Blob): Promise<Blob> => blob;
const result = (status: MediaUploadStatus, name: string): MediaUploadResult => ({ status, asset: asset(name) });

describe('uploadImages', () => {
  const target = { folder: 'home' };

  it('uploads the files one after another to the folder, and says how many were saved', async () => {
    const calls: string[] = [];
    const uploader: MediaUploader = {
      upload: async (photo, to) => (calls.push(`${(photo as File).name}@${to.folder}`), result('created', (photo as File).name)),
    };
    const summary = await uploadImages([file('a'), file('b')], target, uploader, { prepare: ready });
    expect(calls).toEqual(['a.png@home', 'b.png@home']);
    expect(summary.created.map((saved) => saved.name)).toEqual(['a.png', 'b.png']);
    expect(summary).toMatchObject({ existing: 0, conflicts: [], failed: [] });
  });

  it('counts an image that was already there and names one whose name belongs to another image, without replacing anything', async () => {
    const replaced: boolean[] = [];
    const uploader: MediaUploader = {
      upload: async (photo, _to, options) => {
        replaced.push(!!options?.replace);
        const name = (photo as File).name;
        return name === 'a.png' ? result('exists', 'a') : name === 'b.png' ? result('name_conflict', 'b') : result('created', 'c');
      },
    };
    const summary = await uploadImages([file('a'), file('b'), file('c')], target, uploader, { prepare: ready });
    expect(summary).toMatchObject({ existing: 1, conflicts: ['b.png'] });
    expect(summary.created).toHaveLength(1);
    expect(replaced).toEqual([false, false, false]);
  });

  it('reports the files that could not be prepared or uploaded and keeps going with the rest', async () => {
    const uploader: MediaUploader = {
      upload: async (photo) => {
        if ((photo as File).name === 'b.png') throw new Error('boom');
        return result('created', (photo as File).name);
      },
    };
    const prepare = async (blob: Blob): Promise<Blob> => {
      if ((blob as File).name === 'a.png') throw new Error('Elige una imagen JPG, PNG, WebP o AVIF.');
      return blob;
    };
    const summary = await uploadImages([file('a'), file('b'), file('c')], target, uploader, { prepare });
    expect(summary.failed).toEqual([
      { name: 'a.png', reason: 'Elige una imagen JPG, PNG, WebP o AVIF.' },
      { name: 'b.png', reason: 'No se pudo subir la imagen.' },
    ]);
    expect(summary.created.map((saved) => saved.name)).toEqual(['c.png']);
  });

  it('tells the progress before each file and stops when asked', async () => {
    const progress: [number, number][] = [];
    const controller = new AbortController();
    const uploader: MediaUploader = {
      upload: async (photo) => {
        controller.abort();
        return result('created', (photo as File).name);
      },
    };
    const summary = await uploadImages([file('a'), file('b')], target, uploader, {
      prepare: ready,
      onProgress: (done, total) => progress.push([done, total]),
      signal: controller.signal,
    });
    expect(progress).toEqual([[0, 2]]);
    expect(summary.created).toHaveLength(1);
  });
});
