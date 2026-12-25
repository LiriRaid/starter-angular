import { Injectable } from '@angular/core';

import { sampleId } from '@shared/data/sample-delay';
import type { MediaLibrary, MediaListQuery, MediaPage, MediaSummary } from './media-library';
import type { MediaAsset, MediaUploadResult, MediaUploadTarget, MediaUploader } from './media-uploader';

const PAGE = 24;

/**
 * La biblioteca de ejemplo: lo que se sube se ve en la biblioteca, se puede elegir de nuevo y borrar, hasta recargar. Las
 * fotos son direcciones `blob:` de este navegador, así que el diseño de la tienda no las guarda (los campos lo avisan).
 * Para guardarlas de verdad, da `HttpMediaUploader` y `HttpMediaLibrary` (o los tuyos) en `app.config.ts`.
 */
@Injectable()
export class InMemoryMediaStore implements MediaLibrary, MediaUploader {
  private assets: MediaAsset[] = [];

  async upload(photo: Blob, target: MediaUploadTarget, options?: { readonly replace?: boolean }): Promise<MediaUploadResult> {
    const name = (photo as File).name?.replace(/\.[^.]+$/, '') || `imagen-${this.assets.length + 1}`;
    const bucket = target.bucket ?? 'site-images';
    const taken = this.assets.find((asset) => asset.bucket === bucket && asset.folder === target.folder && asset.name === name);
    if (taken && !options?.replace) return { status: 'name_conflict', asset: taken };
    const asset: MediaAsset = {
      id: sampleId('m'),
      bucket,
      folder: target.folder,
      path: `${target.folder}/${name}`,
      name,
      mimeType: photo.type,
      bytes: photo.size,
      createdAt: new Date().toISOString(),
      url: URL.createObjectURL(photo),
    };
    this.assets = [asset, ...this.assets.filter((other) => other !== taken)];
    return { status: taken ? 'replaced' : 'created', asset };
  }

  async list({ bucket, folder, text, cursor, limit = PAGE }: MediaListQuery): Promise<MediaPage> {
    const query = text?.trim().toLowerCase() ?? '';
    const matching = this.assets.filter((asset) => asset.bucket === bucket && (!folder || asset.folder === folder) && (!query || asset.name.toLowerCase().includes(query)));
    const start = cursor ? matching.findIndex((asset) => asset.createdAt < cursor) : 0;
    const page = start < 0 ? [] : matching.slice(start, start + limit);
    return { assets: page, next: page.length === limit && start + limit < matching.length ? (page.at(-1)?.createdAt ?? null) : null };
  }

  async remove(id: string): Promise<void> {
    this.assets = this.assets.filter((asset) => asset.id !== id);
  }

  async summary(): Promise<MediaSummary> {
    const count = (bucket: MediaAsset['bucket']) => this.assets.filter((asset) => asset.bucket === bucket).length;
    const perFolder = Object.fromEntries(
      [...new Set(this.assets.map((asset) => `${asset.bucket}/${asset.folder}`))].map((key) => [key, this.assets.filter((asset) => `${asset.bucket}/${asset.folder}` === key).length]),
    );
    return {
      site: count('site-images'),
      products: count('product-images'),
      bytes: this.assets.reduce((sum, asset) => sum + asset.bytes, 0),
      folders: new Set(this.assets.filter((asset) => asset.bucket === 'site-images').map((asset) => asset.folder)).size,
      perFolder,
    };
  }
}
