import { ChangeDetectionStrategy, Component, computed, inject, input, output, signal } from '@angular/core';
import { DomSanitizer } from '@angular/platform-browser';

import { BUSINESS } from '@core/common/business';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

/** El marco con el que sale todo correo de la tienda, para ver una respuesta como la recibe el cliente. */
const framed = (body: string): string =>
  `<div style="font-family:Arial,sans-serif;max-width:560px;color:#1f1d1b"><h1 style="font-size:20px;margin:0 0 16px"><img src="${new URL(BUSINESS.logo, BUSINESS.site).href}" width="48" height="48" alt="${BUSINESS.name}" style="vertical-align:middle;margin-right:10px">${BUSINESS.name}</h1>${body}</div>`;

/** El subrayado de lo buscado dentro del marco (ver `sa-thread-find`). */
const MARK = '<style>::highlight(thread-find){text-decoration:underline;text-decoration-thickness:2px;background-color:#ffe58a}</style>';
/** Una dirección de fuera, pedida siempre por https: es lo único que deja pasar la política del marco. */
const secure = (value: string): string => value.replace(/(^|[\s,('"])(?:https?:)?\/\/(?=[^\s/])/gi, '$1https://');

/**
 * Lo de un correo ajeno sin lo que actúa solo (redirigir, incrustar, cargar hojas o enviar), con sus estilos y los colores
 * de su página, los enlaces siempre aparte y lo de internet por https. `remote` dice si trae algo de fuera que pedir.
 */
const inert = (html: string): { readonly markup: string; readonly remote: boolean } => {
  const page = new DOMParser().parseFromString(html, 'text/html');
  page.querySelectorAll('script, meta, link, base, iframe, frame, object, embed, form').forEach((element) => element.remove());
  let remote = false;
  const fetched = (value: string): string => {
    const next = secure(value);
    remote ||= next.includes('https://');
    return next;
  };
  for (const element of Array.from(page.querySelectorAll('*'))) {
    for (const { name, value } of Array.from(element.attributes)) {
      if (name.startsWith('on')) element.removeAttribute(name);
      else if (name === 'src' || name === 'srcset' || name === 'background' || name === 'poster') element.setAttribute(name, fetched(value));
      else if (name === 'style' && value.includes('url(')) element.setAttribute(name, fetched(value));
    }
    if (element.localName === 'a' || element.localName === 'area') {
      element.setAttribute('target', '_blank');
      element.setAttribute('rel', 'noopener noreferrer');
    }
    if (element.localName === 'style' && element.textContent?.includes('url(')) element.textContent = fetched(element.textContent);
  }
  const { body, documentElement: root } = page;
  const paint = (name: string): string | null => body.getAttribute(name) ?? root.getAttribute(name);
  const ink = paint('text');
  body.setAttribute('style', ['margin:0;padding:16px', `background:${paint('bgcolor') ?? '#fff'}`, ink && `color:${ink}`, root.getAttribute('style'), body.getAttribute('style')].filter(Boolean).join(';'));
  return { markup: Array.from(page.head.querySelectorAll('style'), (style) => style.outerHTML).join('') + body.outerHTML, remote };
};

/**
 * El diseño de un correo, tal como se manda o como llegó. Va en un marco aparte y sin permiso para ejecutar nada (`sandbox` sin
 * `allow-scripts`): así se conserva su estilo sin que toque el panel.
 */
@Component({
  selector: '__PREFIX__-mail-design',
  imports: [SaNativeButton],
  template: `@if (remote() && !images()) {
      <button sa-button type="button" class="mail-design-images text-caption-2-semibold" (click)="images.set(true)">Mostrar imágenes</button>
    }
    <iframe title="Así se ve el correo" sandbox="allow-same-origin allow-popups allow-popups-to-escape-sandbox" [srcdoc]="page()" [style.height.px]="height()" (load)="fit($event)"></iframe>`,
  styles: `
    :host {
      display: block;
      overflow: hidden;
      width: min(36rem, 100%);
      border-radius: 0.75rem;
      background: #fff;
    }

    .mail-design-images {
      width: 100%;
      padding: 0.4rem 0.75rem;
      color: #1f1d1b;
      background: #f1efe9;
      cursor: pointer;
    }

    iframe {
      display: block;
      width: 100%;
      border: 0;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MailDesign {
  private readonly sanitizer = inject(DomSanitizer);
  readonly html = input.required<string>();
  /** El correo ya trae su marco; una respuesta, solo su texto. */
  readonly frame = input(false);
  /** Llegó de fuera: se le quita lo que actúa y no carga nada de internet hasta que se pida. */
  readonly external = input(false);
  protected readonly images = signal(false);
  private readonly foreign = computed(() => (this.external() ? inert(this.html()) : null));
  protected readonly remote = computed(() => this.foreign()?.remote ?? false);
  readonly sized = output();
  protected readonly height = signal(160);
  private told = false;
  protected readonly page = computed(() => {
    const foreign = this.foreign();
    // Lo que sale del negocio tampoco carga de cualquier sitio: un dato del cliente sin escapar podría meter una imagen que rastrea.
    const images = foreign ? `data:${this.images() ? ' https:' : ''}` : `data: 'self' ${new URL(BUSINESS.logo, BUSINESS.site).origin}`;
    const policy = `<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src ${images}; font-src data:;">`;
    const body = foreign ? foreign.markup : `<body style="margin:0;padding:16px;background:#fff">${this.frame() ? framed(this.html()) : this.html()}</body>`;
    return this.sanitizer.bypassSecurityTrustHtml(`<!doctype html><meta charset="utf-8">${policy}<base target="_blank">${MARK}${body}`);
  });

  protected fit(event: Event): void {
    const page = (event.target as HTMLIFrameElement).contentDocument;
    // El navegador avisa primero de la página en blanco, antes de que llegue el correo.
    if (!page || page.URL === 'about:blank') return;
    const height = page.documentElement.scrollHeight;
    if (!height) return;
    this.height.set(height);
    // Solo la primera vez: volver a cargarlo (al mostrar las imágenes) no debe mover el hilo.
    if (this.told) return;
    this.told = true;
    this.sized.emit();
  }
}
