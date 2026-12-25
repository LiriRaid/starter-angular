/**
 * La dirección de tu API. Vacía, las llamadas van al mismo dominio que la tienda (`/api/...`). Al prerenderizar no hay
 * dominio: lo que se lee en el servidor (el diseño, el catálogo) necesita la dirección completa, `https://api.tu-tienda.com`.
 */
export const API_ORIGIN = '';

/** Cómo se cuenta un fallo: recibe el estado HTTP (0 sin conexión) y el código de `{ error: { code } }`. */
export type ApiMessages = Readonly<Record<string, string>>;

export interface ApiRequestOptions {
  readonly method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  /** Con cuerpo viaja como JSON; un `FormData` viaja tal cual (archivos). */
  readonly body?: unknown;
  readonly timeout?: number;
  readonly messages?: ApiMessages;
}

const FALLBACK = 'No se pudo completar. Revisa tu conexión e inténtalo de nuevo.';

/**
 * La única forma de llamar a tu API desde los adaptadores HTTP (`http-*.ts`): con la cookie de la sesión del cliente, sin
 * caché, con tiempo límite y con el fallo contado en palabras del cliente. Ajusta aquí lo que tu backend pida a todas las
 * llamadas (una cabecera, un token).
 */
export async function apiRequest<T>(path: string, { method = 'GET', body, timeout = 15000, messages }: ApiRequestOptions = {}): Promise<T> {
  const form = typeof FormData !== 'undefined' && body instanceof FormData;
  const response = await fetch(`${API_ORIGIN}${path}`, {
    method,
    credentials: 'include',
    cache: 'no-store',
    signal: AbortSignal.timeout(timeout),
    headers: body === undefined || form ? {} : { 'content-type': 'application/json' },
    body: body === undefined ? undefined : form ? (body as FormData) : JSON.stringify(body),
  }).catch(() => {
    throw new Error(FALLBACK);
  });
  if (response.status === 204) return undefined as T;
  const data = (await response.json().catch(() => undefined)) as unknown;
  if (!response.ok || data === undefined) {
    const code = (data as { error?: { code?: string } } | undefined)?.error?.code ?? '';
    throw Object.assign(new Error(messages?.[code] ?? FALLBACK), { code });
  }
  return data as T;
}
