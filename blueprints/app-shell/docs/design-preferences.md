# Preferencias de diseño: cambia el diseño de la plataforma desde producción

The administrator opens **Preferencias de Diseño** (`/preference-design`), picks another layout, presses _Guardar
cambios_ y, un momento después, todos los que usan la plataforma reciben el aviso de que el diseño cambió y recargan la página para
verlo. Sin cambiar código y sin desplegar. Este documento explica lo que necesitas para conectarlo con tu servidor. El lado del cliente
está en `src/app/core/design-preferences` (lee primero su README).

```
 administrador            tu API                        los demás
 ┌───────────────┐  PUT   ┌───────────────┐  aviso     ┌─────────────────┐
 │ preferences   │───────▶│ one document  │───────────▶│ "El diseño de la │
 │ página        │        │ { version,    │ (sondeo o  │ plataforma       │
 └───────────────┘        │  preferences }│  WebSocket)│ cambió" [Recargar]│
                          └───────┬───────┘            └─────────────────┘
                                  │ GET al arrancar la app
```

No se guarda nada en el navegador (`localStorage` y `sessionStorage` son de cada navegador: nadie más lo vería) y
nada se aplica solo: el aviso ofrece recargar, así nadie queda interrumpido en mitad de una tarea.
Hay un solo documento pequeño para toda la plataforma, así que no hay nada que cachear por usuario ni nadie a quien
mandarle datos pesados: el aviso lleva solo la nueva `version`.

Recién creado, el documento vive en memoria (`MemoryDesignPreferencesStore`): los cambios se aplican, pero duran hasta que
se recarga la página y nadie más los ve. Conecta tu servidor con las dos piezas de abajo.

## 1. El documento: `DESIGN_PREFERENCES_STORE`

In `app.config.ts`:

```ts
provideDesignPreferences({
  store: () =>
    new HttpDesignPreferencesStore({
      url: '/api/design-preferences',
      headers: () => ({ authorization: `Bearer ${readSessionToken()}` }), // tu propia función
      canSave: inject(Session).isAdmin, // un Signal<boolean>: solo el administrador ve habilitado "Guardar cambios"
    }),
});
```

`HttpDesignPreferencesStore` le habla así a tu API (usa `fetch` y envía las cookies; para usar `HttpClient` y sus
interceptores, escribe una clase que implemente `DesignPreferencesStore` e inyéctala):

| Petición                              | Respuesta                                                                                                                                |
| ------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `GET /api/design-preferences`         | `200 { "version": "…", "preferences": { … } }`, o `404` mientras nadie haya guardado uno                                                 |
| `PUT /api/design-preferences`         | cuerpo `{ "preferences": { … } }`; `200 { "version": "…", "preferences": { … } }` con la versión **nueva**, `403` si no es administrador |
| `GET /api/design-preferences/version` | `200 { "version": "…" }` (solo para el notificador por sondeo y para ponerse al día tras una reconexión)                                 |

- `version` es cualquier texto que cambie en cada guardado: un contador, una marca de tiempo, una revisión de la fila.
- La aplicación espera como mucho cinco segundos el `GET`; si no responde, arranca con el diseño por defecto.
- El cliente conserva solo los valores que entiende, así que un documento viejo o editado nunca rompe la página.
- `canSave` es una comodidad de la pantalla. **El servidor tiene que rechazar el `PUT` de quien no pueda guardar.**

## 2. El aviso: `DESIGN_CHANGE_NOTIFIER`

Un notificador solo informa la versión del diseño que se guardó. Elige uno o escribe el tuyo (la interfaz tiene dos
métodos, `connect(listener)` y `disconnect()`).

**Sondeo, sin sockets.** Pide `GET /api/design-preferences/version` cada minuto, y cuando vuelve una pestaña que estaba
en segundo plano (nunca mientras está oculta):

```ts
provideDesignPreferences({
  store: () => new HttpDesignPreferencesStore({ url: '/api/design-preferences' }),
  notifier: () => new PollingDesignChangeNotifier({ url: '/api/design-preferences/version' }),
});
```

**Tiempo real, WebSocket.** El servidor envía `{ "type": "design-changed", "version": "…" }` a todas las conexiones cuando
alguien guarda. El notificador se reconecta con espera creciente y, como un canal no repite lo que un cliente desconectado
se perdió, pide la versión una vez después de cada reconexión:

```ts
provideDesignPreferences({
  store: () => new HttpDesignPreferencesStore({ url: '/api/design-preferences' }),
  notifier: () =>
    new WebSocketDesignChangeNotifier({
      url: () => `wss://api.example.com/design?token=${readSessionToken()}`, // una función: un token nuevo en cada conexión
      versionUrl: '/api/design-preferences/version',
    }),
});
```

El navegador no puede poner cabeceras en un WebSocket, así que el token viaja en la dirección o en el primer mensaje; el
servidor debe autenticar la conexión antes de aceptarla.

A quien guardó no se le avisa de su propio cambio.

## 3. Un servidor mínimo

Node 22, sin dependencias; guarda el documento en un archivo y responde las tres peticiones (`design-server.mjs`). El
administrador es quien envíe `x-role: admin`: cambia `isAdministrator` por tu autenticación.

```js
import { createServer } from 'node:http';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';

const FILE = 'design-preferences.json';
let document = existsSync(FILE) ? JSON.parse(readFileSync(FILE, 'utf8')) : null;

const isAdministrator = (request) => request.headers['x-role'] === 'admin'; // your authentication goes here
const send = (response, status, body) => {
  response.writeHead(status, { 'content-type': 'application/json', 'cache-control': 'no-cache' });
  response.end(body === undefined ? undefined : JSON.stringify(body));
};

createServer(async (request, response) => {
  const { pathname } = new URL(request.url, 'http://localhost');
  if (pathname === '/api/design-preferences/version' && request.method === 'GET') {
    return document ? send(response, 200, { version: document.version }) : send(response, 404);
  }
  if (pathname !== '/api/design-preferences') return send(response, 404);
  if (request.method === 'GET')
    return document ? send(response, 200, document) : send(response, 404);
  if (request.method === 'PUT') {
    if (!isAdministrator(request)) return send(response, 403);
    let text = '';
    for await (const chunk of request) text += chunk;
    let preferences;
    try {
      ({ preferences } = JSON.parse(text));
    } catch {
      return send(response, 400);
    }
    document = { version: String(Date.now()), preferences };
    writeFileSync(FILE, JSON.stringify(document));
    return send(response, 200, document);
  }
  send(response, 405);
}).listen(3000);
```

Ejecútalo con `node design-server.mjs` y deja que `ng serve` llegue a él sin CORS con un `proxy.conf.json`
(`{ "/api": { "target": "http://localhost:3000" } }`) y `ng serve --proxy-config proxy.conf.json`. Envía la cabecera del
administrador desde la aplicación (`headers: () => ({ 'x-role': 'admin' })`) para que te permita guardar.

### Varios servidores, una caché y tiempo real con Redis

Con más de una instancia de tu API, guarda el documento donde todas lo vean (una fila de la base de datos, o una clave de Redis
delante de ella: `GET design:preferences`) y usa pub/sub de Redis para avisar a cada instancia de que cambió, así cada una
puede empujar el aviso a sus propias conexiones WebSocket:

```js
// en cada guardado, después de escribir el documento
await redis.set('design:preferences', JSON.stringify(document));
await redis.publish('design-changed', document.version);

// en cada instancia
const subscriber = redis.duplicate();
await subscriber.subscribe('design-changed');
subscriber.on('message', (_channel, version) => {
  for (const socket of sockets) socket.send(JSON.stringify({ type: 'design-changed', version }));
});
```

Pub/sub no guarda historial: una instancia o un cliente que no estaba se pierde el mensaje, por eso el cliente pide la
versión al reconectarse. El documento sigue siendo pequeño e igual para todos, así que puede ir detrás de cualquier caché;
mantén `Cache-Control: no-cache` (revalidar) en las tres peticiones para que al recargar llegue siempre la versión actual.
