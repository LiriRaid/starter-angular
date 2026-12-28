import { excelFile, pdfFile } from './report-files';
import { reportSheets } from './report-sheets';
import { sampleReport } from './report.testing';

const start = (blob: Blob) => blob.slice(0, 4).text();

describe('report files', () => {
  it('writes a real Excel file', async () => {
    const file = await excelFile(reportSheets(sampleReport()));
    expect(await start(file)).toMatch(/^PK/);
    expect(file.size).toBeGreaterThan(2000);
  });

  it('writes a real PDF, also when a sheet has nothing to show', async () => {
    const report = { ...sampleReport(), products: [] };
    const file = await pdfFile(reportSheets(report), { from: '2026-03-01', to: '2026-03-31' });
    expect(await start(file)).toBe('%PDF');
    expect(file.size).toBeGreaterThan(2000);
  });
});
