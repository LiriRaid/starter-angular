import { InjectionToken } from '@angular/core';

/** Dibuja las páginas de un PDF dentro de `host` con pdf.js, que se descarga al abrir la primera vista previa. */
export type PdfRenderer = (file: Blob, host: HTMLElement) => Promise<void>;

const renderPdf: PdfRenderer = async (file, host) => {
  const pdfjs = await import('pdfjs-dist');
  pdfjs.GlobalWorkerOptions.workerSrc = new URL('assets/pdfjs/pdf.worker.min.mjs', document.baseURI).href;
  const task = pdfjs.getDocument({ data: new Uint8Array(await file.arrayBuffer()) });
  try {
    const source = await task.promise;
    const pages: HTMLCanvasElement[] = [];
    for (let number = 1; number <= source.numPages; number++) {
      const page = await source.getPage(number);
      // Dibujada más grande que en pantalla, se lee nítida también al acercar.
      const viewport = page.getViewport({ scale: 2.5 });
      const canvas = document.createElement('canvas');
      canvas.width = viewport.width;
      canvas.height = viewport.height;
      canvas.className = 'mx-auto block h-auto rounded-md border border-(--app-border-color) bg-white';
      // El visor decide el ancho (acercar, alejar, ajustar) sin volver a dibujar.
      canvas.style.width = 'var(--page-width, 100%)';
      canvas.setAttribute('role', 'img');
      canvas.setAttribute('aria-label', `Página ${number} de ${source.numPages}`);
      await page.render({ canvas, viewport }).promise;
      pages.push(canvas);
    }
    host.replaceChildren(...pages);
  } finally {
    await task.destroy();
  }
};

/** Abre el diálogo de impresión del navegador con el PDF, desde un marco oculto que se reutiliza. */
export type PdfPrinter = (file: Blob) => Promise<void>;

let printFrame: HTMLIFrameElement | undefined;

const printPdf: PdfPrinter = (file) =>
  new Promise((resolve, reject) => {
    if (printFrame) {
      URL.revokeObjectURL(printFrame.src);
      printFrame.remove();
    }
    const frame = document.createElement('iframe');
    printFrame = frame;
    frame.hidden = true;
    frame.onload = () => {
      try {
        frame.contentWindow!.focus();
        frame.contentWindow!.print();
        resolve();
      } catch (error) {
        reject(error);
      }
    };
    frame.onerror = () => reject(new Error('print'));
    frame.src = URL.createObjectURL(file);
    document.body.append(frame);
  });

export const PDF_PRINTER = new InjectionToken<PdfPrinter>('PDF_PRINTER', { providedIn: 'root', factory: () => printPdf });

export const PDF_RENDERER = new InjectionToken<PdfRenderer>('PDF_RENDERER', { providedIn: 'root', factory: () => renderPdf });
