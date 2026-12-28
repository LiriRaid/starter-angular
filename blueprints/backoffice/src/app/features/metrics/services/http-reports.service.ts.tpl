import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { ReportsService, type SalesReport } from './reports.service';

/** Los reportes contra tu API: `GET /api/reports?from=AAAA-MM-DD&to=AAAA-MM-DD` → `SalesReport`. */
@Injectable()
export class HttpReportsService extends ReportsService {
  override sales(from: string, to: string): Promise<SalesReport> {
    return apiRequest<SalesReport>(`/api/reports?from=${from}&to=${to}`, {
      messages: (status) => (status === 403 ? 'No tienes permiso para ver los reportes.' : 'No se pudo cargar el reporte. Inténtalo de nuevo.'),
    });
  }
}
