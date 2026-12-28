import { apiFetch } from '@core/http/api-request';

/** Por qué se rechaza un adjunto: se cuenta igual en el chat y en el buzón. */
export const ATTACHMENT_MESSAGES: Readonly<Record<string, string>> = {
  BODY_TOO_LARGE: 'El archivo pesa más de 5 MB.',
  UNSUPPORTED_MEDIA_TYPE: 'Solo fotos o PDF.',
  INVALID_IMAGE: 'El archivo no es una foto ni un PDF válido.',
};

/** Sube un adjunto tal cual, con su nombre en una cabecera. `message` cuenta el fallo, como en `apiRequest`. */
export async function uploadAttachment<T>(url: string, file: File, message: (status: number, code: string) => string): Promise<T> {
  const response = await apiFetch(url, {
    method: 'POST',
    credentials: 'same-origin',
    headers: { 'content-type': file.type, 'x-file-name': encodeURIComponent(file.name) },
    body: file,
    signal: AbortSignal.timeout(60000),
  }).catch(() => null);
  const data = (await response?.json().catch(() => undefined)) as (T & { error?: { code?: string } }) | undefined;
  if (!response?.ok || !data) throw new Error(message(response?.status ?? 0, data?.error?.code ?? ''));
  return data;
}
