import type { MediaUploadResult, MediaUploadStatus } from './media-uploader';

/** Lo que responde un almacenamiento que guardó una foto, para las pruebas. */
export const uploaded = (url: string, status: MediaUploadStatus = 'created'): MediaUploadResult => ({
  status,
  asset: { id: 'asset-1', bucket: 'site-images', folder: 'home', path: 'home/x.webp', name: 'foto', mimeType: 'image/webp', bytes: 4, createdAt: '2026-12-21T00:00:00Z', url },
});
