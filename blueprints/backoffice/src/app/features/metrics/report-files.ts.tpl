import { BUSINESS } from '@core/common/business';
import { downloadFile } from '@shared/utils/download-file';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { slugify } from '@shared/utils/slugify';
import type { ReportRange } from './report-range';
import { cellText, columnAlign, shortDate, type Cell, type ReportSheet } from './report-sheets';

const PDF_TYPE = 'application/pdf';
const EXCEL_TYPE = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

// Las dos librerías se descargan al pedir el primer archivo, no al abrir el panel.

export async function excelFile(sheets: readonly ReportSheet[]): Promise<Blob> {
  const { default: writeXlsxFile } = await import('write-excel-file/universal-single-thread');
  const cell = (value: Cell) =>
    typeof value === 'object' ? { value: value.money, type: Number, format: '"L "#,##0.00' } : typeof value === 'number' ? { value, type: Number } : { value, type: String };
  return writeXlsxFile(
    sheets.map((sheet) => ({
      sheet: sheet.title,
      columns: sheet.columns.map((column) => ({ width: column.width })),
      stickyRowsCount: 1,
      data: [
        sheet.columns.map((column, index) => ({ value: column.label, type: String, fontWeight: 'bold' as const, align: columnAlign(index) })),
        ...sheet.rows.map((row) => row.map((value, index) => ({ ...cell(value), align: columnAlign(index) }))),
      ],
    })),
  ).toBlob();
}

export async function pdfFile(sheets: readonly ReportSheet[], range: ReportRange): Promise<Blob> {
  const [{ jsPDF }, { autoTable }] = await Promise.all([import('jspdf'), import('jspdf-autotable')]);
  const doc = new jsPDF({ unit: 'pt', format: 'letter' });
  const margin = 40;
  const height = doc.internal.pageSize.getHeight();
  const width = doc.internal.pageSize.getWidth();
  doc.setFontSize(16).text(`${BUSINESS.name} · Reporte de ventas`, margin, 48);
  doc.setFontSize(10).text(`Del ${shortDate(range.from)} al ${shortDate(range.to)} · Montos en ${CURRENCY_SYMBOL}`, margin, 66);
  let top = 96;
  for (const sheet of sheets) {
    // Un título nunca queda solo al pie de una página.
    if (top > height - 110) {
      doc.addPage();
      top = 56;
    }
    doc.setFontSize(12).text(sheet.title, margin, top);
    autoTable(doc, {
      startY: top + 8,
      margin: { left: margin, right: margin, bottom: 48 },
      head: [sheet.columns.map((column) => column.label)],
      body: sheet.rows.length ? sheet.rows.map((row) => row.map(cellText)) : [[{ content: 'Sin datos en este periodo', colSpan: sheet.columns.length }]],
      styles: { fontSize: 9, cellPadding: 4 },
      headStyles: { fillColor: [38, 38, 38], textColor: 255, halign: 'center' },
      columnStyles: Object.fromEntries(sheet.columns.map((_, index) => [index, { halign: columnAlign(index) }])),
      // `columnStyles` no llega al encabezado.
      didParseCell: ({ section, column, cell }) => {
        if (section === 'head') cell.styles.halign = columnAlign(column.index);
      },
    });
    top = (doc as unknown as { lastAutoTable: { finalY: number } }).lastAutoTable.finalY + 30;
  }
  const pages = doc.getNumberOfPages();
  for (let page = 1; page <= pages; page++) {
    doc.setPage(page).setFontSize(8).text(`Página ${page} de ${pages}`, width - margin, height - 20, { align: 'right' });
  }
  return doc.output('blob');
}

export async function downloadReport(format: 'pdf' | 'excel', sheets: readonly ReportSheet[], range: ReportRange): Promise<void> {
  const name = `${slugify(BUSINESS.name)}-reporte-${range.from}_${range.to}`;
  if (format === 'pdf') downloadFile(await pdfFile(sheets, range), PDF_TYPE, `${name}.pdf`);
  else downloadFile(await excelFile(sheets), EXCEL_TYPE, `${name}.xlsx`);
}
