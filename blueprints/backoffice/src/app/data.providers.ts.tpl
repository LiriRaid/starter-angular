import { inject, Injector, makeEnvironmentProviders, type EnvironmentProviders } from '@angular/core';

import { sampleSkeletonHints } from './sample-skeleton-hints';

import { HttpPresenceTransport } from '@core/presence/http-presence.transport';
import { PRESENCE_TRANSPORT } from '@core/presence/presence.transport';
import { HttpSessionSource } from '@core/session/http-session.source';
import { InMemorySessionSource } from '@core/session/in-memory-session.source';
import { SessionSource } from '@core/session/session.source';
import { CustomersService } from '@features/customers/services/customers.service';
import { HttpCustomersService } from '@features/customers/services/http-customers.service';
import { InMemoryCustomersService } from '@features/customers/services/in-memory-customers.service';
import { HttpReportsService } from '@features/metrics/services/http-reports.service';
import { InMemoryReportsService } from '@features/metrics/services/in-memory-reports.service';
import { ReportsService } from '@features/metrics/services/reports.service';
import { HttpUsersService } from '@features/users/http-users.service';
import { InMemoryUsersService } from '@features/users/in-memory-users.service';
import { UsersService } from '@features/users/users.service';
import { ChatsService } from '@shared/inbox/chats.service';
import { HttpChatsService } from '@shared/inbox/http-chats.service';
import { HttpInboxService } from '@features/mail/services/http-inbox.service';
import { HttpPendingSource } from '@shared/inbox/http-pending.source';
import { InboxService } from '@features/mail/services/inbox.service';
import { InMemoryChatsService } from '@shared/inbox/in-memory-chats.service';
import { InMemoryInboxService } from '@features/mail/services/in-memory-inbox.service';
import { InMemoryPendingSource, SAMPLE_UNREAD_MAIL } from '@shared/inbox/in-memory-pending.source';
import { PendingSource } from '@shared/inbox/pending.source';
import { HttpMediaLibrary } from '@shared/media-library/http-media-library';
import { HttpMediaUploader } from '@shared/media-library/http-media-uploader';
import { InMemoryMediaStore } from '@shared/media-library/in-memory-media.store';
import { MEDIA_LIBRARY } from '@shared/media-library/media-library';
import { MEDIA_UPLOADER } from '@shared/media-library/media-uploader';
import { HttpOrdersService } from '@shared/orders/http-orders.service';
import { InMemoryOrdersService } from '@shared/orders/in-memory-orders.service';
import { OrdersService } from '@shared/orders/orders.service';
import { HttpProductsService } from '@shared/products/http-products.service';
import { InMemoryProductsService } from '@shared/products/in-memory-products.service';
import { ProductsService } from '@shared/products/products.service';

/**
 * Los datos de ejemplo: cada puerto con su versión en memoria, que reacciona a lo que se hace en el panel (aprobar un
 * pedido, crear un rol, responder un chat…) hasta recargar. Así se ve la app completa antes de tener backend.
 *
 * Para conectar tu API dominio por dominio, deja esta línea en `app.config.ts` y agrega después lo que ya tengas:
 * `{ provide: OrdersService, useClass: HttpOrdersService }`. Con todo listo, cámbiala por `provideHttpData()`.
 */
export function provideSampleData(): EnvironmentProviders {
  return makeEnvironmentProviders([
    {
      provide: InMemorySessionSource,
      useFactory: () => {
        const injector = inject(Injector);
        const source = new InMemorySessionSource();
        // Lo que tu API mandaría al entrar para que el skeleton mida lo que va a llegar (ver `sample-skeleton-hints.ts`).
        source.hints = () => sampleSkeletonHints(injector);
        return source;
      },
    },
    { provide: SessionSource, useExisting: InMemorySessionSource },
    InMemoryProductsService,
    { provide: ProductsService, useExisting: InMemoryProductsService },
    InMemoryOrdersService,
    { provide: OrdersService, useExisting: InMemoryOrdersService },
    InMemoryChatsService,
    { provide: ChatsService, useExisting: InMemoryChatsService },
    InMemoryInboxService,
    { provide: InboxService, useExisting: InMemoryInboxService },
    // El correo sin leer que la campana de ejemplo cuenta: lo da el buzón, que es de su feature.
    { provide: SAMPLE_UNREAD_MAIL, useExisting: InMemoryInboxService },
    { provide: PendingSource, useClass: InMemoryPendingSource },
    InMemoryUsersService,
    { provide: UsersService, useExisting: InMemoryUsersService },
    InMemoryCustomersService,
    { provide: CustomersService, useExisting: InMemoryCustomersService },
    InMemoryReportsService,
    { provide: ReportsService, useExisting: InMemoryReportsService },
    InMemoryMediaStore,
    { provide: MEDIA_LIBRARY, useExisting: InMemoryMediaStore },
    { provide: MEDIA_UPLOADER, useExisting: InMemoryMediaStore },
  ]);
}

/**
 * Todos los puertos contra tu API (`http-*.service.ts`). Cada adaptador dice en su comentario qué endpoints espera:
 * ajústalos a tu backend antes de usar esta línea en lugar de `provideSampleData()`.
 */
export function provideHttpData(): EnvironmentProviders {
  return makeEnvironmentProviders([
    { provide: SessionSource, useClass: HttpSessionSource },
    { provide: PRESENCE_TRANSPORT, useClass: HttpPresenceTransport },
    { provide: ProductsService, useClass: HttpProductsService },
    { provide: OrdersService, useClass: HttpOrdersService },
    { provide: ChatsService, useClass: HttpChatsService },
    { provide: InboxService, useClass: HttpInboxService },
    { provide: PendingSource, useClass: HttpPendingSource },
    { provide: UsersService, useClass: HttpUsersService },
    { provide: CustomersService, useClass: HttpCustomersService },
    { provide: ReportsService, useClass: HttpReportsService },
    { provide: MEDIA_LIBRARY, useFactory: () => new HttpMediaLibrary() },
    { provide: MEDIA_UPLOADER, useFactory: () => new HttpMediaUploader() },
  ]);
}
