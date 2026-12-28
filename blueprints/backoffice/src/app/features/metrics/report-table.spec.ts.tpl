import { TestBed } from '@angular/core/testing';
import { ReportTable } from './report-table';
import { reportSheets } from './report-sheets';
import { sampleReport } from './report.testing';

describe('ReportTable', () => {
  const draw = async (id: string) => {
    const fixture = TestBed.createComponent(ReportTable);
    fixture.componentRef.setInput('sheet', reportSheets(sampleReport()).find((sheet) => sheet.id === id));
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  };

  it('draws the sheet with the table of the panel: the name on the left and everything else centred, heading and cells', async () => {
    for (const id of ['days', 'statuses']) {
      const element = await draw(id);
      expect(element.querySelector('sa-table')).not.toBeNull();
      const headings = Array.from(element.querySelectorAll('th'));
      const cells = Array.from(element.querySelectorAll('tbody tr:first-child td'));
      for (const [index, heading] of headings.entries()) {
        const side = index ? 'text-center' : 'text-left';
        expect(heading.classList).toContain(side);
        expect(cells[index]!.classList).toContain(side);
        expect(heading.classList.contains('border-l')).toBe(index > 0);
      }
    }
  });
});
