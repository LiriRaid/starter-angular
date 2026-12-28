import { apiFetch } from '@core/http/api-request';
import { MediaInUseError, type MediaLibrary, type MediaListQuery, type MediaPage, type MediaSummary } from './media-library';

function isAsset(value: unknown): boolean {
  if (!value || typeof value !== 'object') return false;
  const asset = value as Record<string, unknown>;
  const text = (key: string): boolean => typeof asset[key] === 'string';
  const inUse = asset['inUse'];
  return ['id', 'url', 'name', 'folder', 'bucket', 'createdAt'].every(text) && Number.isFinite(asset['bytes']) && (inUse === undefined || typeof inUse === 'boolean');
}

function isPage(value: unknown): value is MediaPage {
  if (!value || typeof value !== 'object') return false;
  const { assets, next } = value as Record<string, unknown>;
  return Array.isArray(assets) && assets.every(isAsset) && (next === null || typeof next === 'string');
}

/** Lee y borra las imágenes de la biblioteca en el Worker de administración, con la sesión HttpOnly. */
export class HttpMediaLibrary implements MediaLibrary {
  async list(query: MediaListQuery): Promise<MediaPage> {
    const params = new URLSearchParams({ bucket: query.bucket });
    const text = query.text?.trim();
    if (query.folder) params.set('folder', query.folder);
    if (text) params.set('q', text);
    if (query.cursor) params.set('cursor', query.cursor);
    if (query.limit) params.set('limit', String(query.limit));
    const response = await apiFetch(`/api/media?${params}`, { method: 'GET', credentials: 'same-origin', signal: AbortSignal.timeout(15000) });
    if (!response.ok) throw new Error('No se pudo cargar la biblioteca.');
    const page: unknown = await response.json();
    if (!isPage(page)) throw new Error('Respuesta de la biblioteca inválida.');
    return page;
  }

  async summary(): Promise<MediaSummary> {
    const response = await apiFetch('/api/media?summary=1', { method: 'GET', credentials: 'same-origin', signal: AbortSignal.timeout(15000) });
    if (!response.ok) throw new Error('No se pudieron contar las imágenes.');
    return (await response.json()) as MediaSummary;
  }

  async remove(id: string): Promise<void> {
    const response = await apiFetch(`/api/media?${new URLSearchParams({ id })}`, { method: 'DELETE', credentials: 'same-origin', signal: AbortSignal.timeout(15000) });
    if (response.status === 409) throw new MediaInUseError();
    // Que ya no exista es lo que se quería: la lista que la mostraba estaba vieja.
    if (!response.ok && response.status !== 404) throw new Error('No se pudo borrar la imagen.');
  }
}
