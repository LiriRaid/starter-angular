/** El servidor dejó de reconocer la sesión (401): la sesión lo escucha, se revisa y, si no vale, vuelve al login. */
export const SESSION_LOST = 'session-lost';

/** Cómo se cuenta un fallo: recibe el estado HTTP (0 sin conexión) y el código de `{ error: { code } }`. */
export type ApiMessages = Readonly<Record<string, string>> | ((status: number, code: string) => string);

export interface ApiRequestOptions {
  readonly method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  /** Con cuerpo viaja como JSON; un `FormData` viaja tal cual (archivos). */
  readonly body?: unknown;
  readonly timeout?: number;
  readonly messages?: ApiMessages;
}

const FALLBACK = 'No se pudo completar. Inténtalo de nuevo.';

const describe = (messages: ApiMessages | undefined, status: number, code: string): string =>
  typeof messages === 'function' ? messages(status, code) : (messages?.[code] ?? FALLBACK);

/** Un `fetch` a tu API que avisa cuando la sesión se perdió. Úsalo para lo que no es JSON (una descarga, un latido). */
export async function apiFetch(input: RequestInfo | URL, init?: RequestInit): Promise<Response> {
  const response = await fetch(input, init);
  if (response.status === 401) window.dispatchEvent(new Event(SESSION_LOST));
  return response;
}

/**
 * La única forma de llamar a tu API desde los adaptadores HTTP (`http-*.service.ts`): con la cookie de la sesión, sin
 * caché, con tiempo límite y con el fallo contado en palabras del usuario. Ajusta aquí lo que tu backend pida a todas
 * las llamadas (una cabecera, la URL base, un token).
 */
export async function apiRequest<T>(url: string, { method = 'GET', body, timeout = 15000, messages }: ApiRequestOptions = {}): Promise<T> {
  const form = typeof FormData !== 'undefined' && body instanceof FormData;
  // Sin conexión o pasado el tiempo, `fetch` falla con un texto del navegador: se cuenta como los demás fallos.
  const response = await apiFetch(url, {
    method,
    credentials: 'same-origin',
    cache: 'no-store',
    signal: AbortSignal.timeout(timeout),
    headers: body === undefined || form ? {} : { 'content-type': 'application/json' },
    body: body === undefined ? undefined : form ? (body as FormData) : JSON.stringify(body),
  }).catch(() => {
    throw new Error(describe(messages, 0, ''));
  });
  if (response.status === 204) return undefined as T;
  const data = (await response.json().catch(() => undefined)) as unknown;
  if (!response.ok || data === undefined) {
    throw new Error(describe(messages, response.status, (data as { error?: { code?: string } } | undefined)?.error?.code ?? ''));
  }
  return data as T;
}
