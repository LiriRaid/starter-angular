import { makeEnvironmentProviders, type EnvironmentProviders } from '@angular/core';

import { ChatService } from '@features/chat/services/chat.service';
import { HttpChatService } from '@features/chat/services/http-chat.service';
import { InMemoryChatService } from '@features/chat/services/in-memory-chat.service';
import { AccountService } from '@shared/account/account.service';
import { HttpAccountService } from '@shared/account/http-account.service';
import { InMemoryAccountService } from '@shared/account/in-memory-account.service';
import { CatalogSource } from '@shared/catalog/catalog.source';
import { HttpCatalogSource } from '@shared/catalog/http-catalog.source';
import { InMemoryCatalogSource } from '@shared/catalog/in-memory-catalog.source';
import { HttpNewsletterService } from '@shared/newsletter/http-newsletter.service';
import { InMemoryNewsletterService } from '@shared/newsletter/in-memory-newsletter.service';
import { NewsletterService } from '@shared/newsletter/newsletter.service';
import { HttpOrdersService } from '@shared/orders/http-orders.service';
import { InMemoryOrdersService } from '@shared/orders/in-memory-orders.service';
import { OrdersService } from '@shared/orders/orders.service';
import { HttpStoreDocumentSource } from '@shared/storefront/http-store-document.source';
import { InMemoryStoreDocumentSource } from '@shared/storefront/in-memory-store-document.source';
import { StoreDocumentSource } from '@shared/storefront/store-document';

/**
 * Los datos de ejemplo: el diseño, el catálogo, la cuenta, los pedidos, el chat y el boletín viven en la memoria del
 * navegador y responden a lo que hace el visitante. Es lo que usa `app.config.ts` hasta que conectas tu backend.
 */
export function provideSampleData(): EnvironmentProviders {
  return makeEnvironmentProviders([
    { provide: StoreDocumentSource, useClass: InMemoryStoreDocumentSource },
    { provide: CatalogSource, useClass: InMemoryCatalogSource },
    { provide: AccountService, useClass: InMemoryAccountService },
    { provide: OrdersService, useClass: InMemoryOrdersService },
    { provide: ChatService, useClass: InMemoryChatService },
    { provide: NewsletterService, useClass: InMemoryNewsletterService },
  ]);
}

/**
 * Tu API: cambia `provideSampleData()` por `provideHttpData()` en `app.config.ts`. Cada adaptador `http-*.ts` dice qué
 * endpoints espera; cámbialos por los tuyos, o cambia uno solo si conectas por partes. La dirección de tu API va en
 * `core/http/api-request.ts`.
 */
export function provideHttpData(): EnvironmentProviders {
  return makeEnvironmentProviders([
    { provide: StoreDocumentSource, useClass: HttpStoreDocumentSource },
    { provide: CatalogSource, useClass: HttpCatalogSource },
    { provide: AccountService, useClass: HttpAccountService },
    { provide: OrdersService, useClass: HttpOrdersService },
    { provide: ChatService, useClass: HttpChatService },
    { provide: NewsletterService, useClass: HttpNewsletterService },
  ]);
}
