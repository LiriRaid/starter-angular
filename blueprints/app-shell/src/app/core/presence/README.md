# core/presence

Quién del equipo está en línea, ausente, ocupado o invisible.

```
presence.service.ts            el estado propio y el de los demás; ausente solo tras un rato sin actividad
real-activity.ts               qué cuenta como actividad real (no el latido ni el foco de la pestaña)
presence.transport.ts          el contrato con el servidor: connect, send, disconnect
in-memory-presence.transport.ts  el de ejemplo: se comporta como un servidor, sin backend
http-presence.transport.ts     contra tu API: PUT /api/presence, un latido cada 30 s y aviso al irse
```

El shell (`features/app-shell/layout/main`) llama a `start()` al abrir y a `stop()` al salir. Para conectar tu
backend, da el transporte en `app.config.ts`: `{ provide: PRESENCE_TRANSPORT, useClass: HttpPresenceTransport }`
(`provideHttpData()` ya lo incluye).
