import { Injectable } from '@angular/core';

import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';
import { sampleDelay } from '@shared/data/sample-delay';
import { sampleStoreDesign } from '@shared/store-design/sample-store-design';
import { StoreDocumentSource } from './store-document';
import { SITE_NAME } from './store-site';

/** La tienda de ejemplo: cuatro páginas con bloques de cada clase, con la paleta de fábrica. */
@Injectable()
export class InMemoryStoreDocumentSource extends StoreDocumentSource {
  override async load(): Promise<unknown> {
    await sampleDelay(120);
    return { storeDesign: sampleStoreDesign(SITE_NAME), storePalette: INITIAL_THEME_PALETTE };
  }
}
