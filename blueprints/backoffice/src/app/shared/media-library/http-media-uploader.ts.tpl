import { apiFetch } from '@core/http/api-request';
import type { MediaUploadResult, MediaUploader, MediaUploadTarget } from './media-uploader';

const STATUSES = ['created', 'replaced', 'exists', 'name_conflict'];

function isUploadResult(value: unknown): value is MediaUploadResult {
  if (!value || typeof value !== 'object') return false;
  const { status, asset } = value as Record<string, unknown>;
  return typeof status === 'string' && STATUSES.includes(status) && !!asset && typeof asset === 'object' && typeof (asset as Record<string, unknown>)['url'] === 'string';
}

/** Sube archivos binarios al Worker de administración, con la sesión HttpOnly. El Worker calcula el hash y decide si ya existe. */
export class HttpMediaUploader implements MediaUploader {
  async upload(photo: Blob, target: MediaUploadTarget, options: { readonly replace?: boolean } = {}): Promise<MediaUploadResult> {
    const name = photo instanceof File ? photo.name.replace(/\.[^.]+$/, '') : 'imagen';
    const query = new URLSearchParams({ bucket: target.bucket ?? 'site-images', folder: target.folder });
    const response = await apiFetch(`/api/media?${query}`, {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'content-type': photo.type, 'x-file-name': encodeURIComponent(name), ...(options.replace ? { 'x-replace': '1' } : {}) },
      body: photo,
      signal: AbortSignal.timeout(30000),
    });
    // 409 no es un fallo: es el nombre ocupado, y quien sube decide.
    if (!response.ok && response.status !== 409) throw new Error('No se pudo subir la imagen.');
    const result: unknown = await response.json();
    if (!isUploadResult(result)) throw new Error('Respuesta de almacenamiento inválida.');
    return result;
  }
}
