# Presencia: conéctala a tu servidor

El lado del cliente de la presencia está en `src/app/core/presence` (lee primero su README). Funciona desde el
primer momento con un transporte en memoria que se comporta como un servidor. Este documento explica lo que necesitas para
construir el real: los mensajes que habla el cliente, las claves de Redis que guardan el estado, las reglas que un servidor
debe seguir y un servidor mínimo en Node.

```
 navegador                        tu API                         Redis
 ┌─────────────┐   WebSocket    ┌──────────────┐  claves, TTL  ┌───────┐
 │ PresenceService ─ transporte ▶│ endpoint de   │──────────────▶│ estado│
 │ (estado, inactivo,│◀─ foto ──│ presencia     │◀──────────────│       │
 │  temporizadores)│◀─ cambios ──│ + difusión    │   pub/sub     └───────┘
 └─────────────┘                 └──────────────┘
```

## 1. Conecta el cliente

En `app.config.ts`, reemplaza `providePresence()` por:

```ts
providePresence({ transport: 'websocket', url: 'wss://api.example.com/presence' });
```

`url` puede ser una función, llamada en cada (re)conexión, para llevar el token de la sesión:

```ts
providePresence({
  transport: 'websocket',
  url: () => `wss://api.example.com/presence?token=${readSessionToken()}`, // tu propia función
});
```

(El navegador no puede poner cabeceras en un WebSocket, así que el token viaja en la dirección o en el primer
mensaje; el servidor debe autenticar la conexión antes de aceptarla.)

## 2. El protocolo: JSON sobre un WebSocket

Cada mensaje es un objeto JSON en una trama de texto con un `type`. El cliente ignora cualquier otra cosa, así que
el mismo socket puede llevar otras funciones.

### Del servidor al cliente

| `type`              | Campos                                                    | Cuándo                                                                      |
| ------------------- | --------------------------------------------------------- | --------------------------------------------------------------------------- |
| `welcome`           | `userId`                                                  | justo después de conectar, para que el cliente sepa quién es                |
| `presence:snapshot` | `payload: [{ userId, status }]`, `timerRemainingSeconds?` | una vez, después de `welcome`: el estado de todos los usuarios              |
| `presence`          | `userId`, `status`, `timerRemainingSeconds?`              | cada vez que un usuario cambia de estado, y también a quien lo cambió (eco) |

```json
{ "type": "welcome", "userId": "42" }
{ "type": "presence:snapshot", "payload": [{ "userId": "42", "status": "online" }, { "userId": "7", "status": "busy" }], "timerRemainingSeconds": 900 }
{ "type": "presence", "userId": "7", "status": "away" }
```

- `status` es `online`, `away`, `busy` o `invisible`. `invisible` es como se ve un usuario desconectado.
- `userId` puede ser texto o número; el cliente lo lee como texto.
- `timerRemainingSeconds` es el tiempo que queda de la duración que el usuario eligió para su estado. En la
  foto inicial es del usuario que se conecta; en un cambio, del usuario del cambio. Omítelo
  cuando no haya duración.

### Del cliente al servidor

```json
{ "type": "presence:set", "status": "busy", "durationMinutes": 60 }
{ "type": "presence:set", "status": "away", "auto": true }
```

- `status`: uno de los cuatro. Rechaza cualquier otro.
- `durationMinutes` (opcional): el estado termina pasado ese tiempo y el usuario vuelve a su
  estado preferido. El menú ofrece 15, 60, 480, 1440 y 4320.
- `auto: true` es el ausente automático por inactividad. **No** debe guardarse como el estado que el usuario
  eligió: ni inicia una duración ni reemplaza su preferencia.

El servidor responde a un cambio difundiendo un evento `presence` a todos, incluido quien lo envió. El
cliente usa ese eco para seguir lo que hacen otras pestañas del mismo usuario; nunca lo devuelve.

## 3. Opcional: cambiar el estado por REST

Si tu API ya tiene un endpoint para el estado, el cliente puede usarlo para enviar mientras el
WebSocket queda para recibir. El cuerpo es el mismo mensaje, sin el `type`:

```http
PATCH /api/me/presence
Content-Type: application/json

{ "status": "busy", "durationMinutes": 60, "auto": false }
```

```http
200 OK
{ "status": "busy" }
```

`422` para un estado que no sea uno de los cuatro. El handler hace exactamente lo que hace el servidor con un
mensaje `presence:set` (sección 5) y luego difunde. En el cliente, envuélvelo en un transporte: conserva el
transporte WebSocket para `connect` y `disconnect`, y reemplaza `send`:

```ts
import { WebSocketPresenceTransport } from '@core/presence/web-socket-presence.transport';
import type { PresenceChange } from '@core/presence/presence.types';

export class RestSendTransport extends WebSocketPresenceTransport {
  override send(change: PresenceChange): void {
    void fetch('/api/me/presence', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(change),
    });
  }
}
```

y provéelo, en lugar de `providePresence(...)`, con el transporte y el arranque del servicio:

```ts
{ provide: PRESENCE_TRANSPORT, useFactory: () => new RestSendTransport({ url }) },
provideAppInitializer(() => { inject(PresenceService).start(); }),
```

## 4. Redis: claves, TTL y expiración

| Clave                          | Tipo   | TTL                        | Qué guarda                                                                                      |
| ------------------------------ | ------ | -------------------------- | ----------------------------------------------------------------------------------------------- |
| `presence:status`              | hash   | ninguno                    | de cada `userId`, su último estado: lo que lee la foto inicial                                  |
| `presence:manual:{userId}`     | string | ninguno                    | el estado que el usuario eligió sin fin: al que vuelve y el que se restaura cuando se reconecta |
| `presence:timer:{userId}`      | string | la duración                | un valor al azar. El TTL **es** el tiempo que queda (`TTL key` da `timerRemainingSeconds`)      |
| `presence:disconnect:{userId}` | string | periodo de gracia + margen | "el último socket de este usuario se cerró y todavía no ha vuelto"                              |

Para qué existe cada una:

- **`presence:status`** es el estado con el que se arma la foto inicial. Guárdalo en tu base de datos si el
  estado debe sobrevivir a un vaciado de Redis; para la presencia basta con Redis.
- **`presence:manual`** separa lo que el usuario _eligió_ de lo que el sistema _dedujo_. El ausente
  automático nunca lo escribe, así que cuando el usuario regresa vuelve a su elección y no a `away`.
  `invisible` es una elección: a quien lo eligió no se le pone `online` al reconectarse.
- **`presence:timer`** hace que una duración sobreviva a una recarga y a un reinicio del servidor: el TTL sigue contando
  en Redis aunque ningún proceso lo mire. El valor es un número al azar para que un temporizador reemplazado por otro
  más nuevo no haga nada al dispararse.
- **`presence:disconnect`** es el periodo de gracia (sección 6).

### Cómo termina una duración

Cuando expira la clave `presence:timer:{userId}` el usuario debe volver a `manual` (u `online`) y el
servidor debe difundirlo. Hay dos formas de enterarse:

1. **Un temporizador en el proceso** (el ejemplo de abajo): `setTimeout` por la duración; al dispararse,
   compara el valor con la clave y, si es el mismo, restaura el estado. Es simple; pierde los temporizadores
   de un proceso que se reinicia, y la clave expira sin que nadie se entere.
2. **Notificaciones de claves de Redis**: activa `notify-keyspace-events Ex`, suscríbete a
   `__keyevent@0__:expired` y atiende las claves que empiezan por `presence:timer:`. Sobrevive a los reinicios
   y funciona con varios procesos del servidor (solo uno debe atender cada evento: usa un candado, como
   `SET presence:lock:{key} 1 NX EX 5`). La clave expirada ya no tiene su valor: por eso la
   preferencia vive en `presence:manual`.

### Varios procesos del servidor

Los sockets viven en el proceso que los aceptó, así que un cambio atendido por un proceso debe llegar a los
sockets de los demás. `PUBLISH presence:events <json>` desde el proceso que atiende el cambio, y
todos los procesos se suscriben y escriben el evento en sus propios sockets. El estado en Redis ya es compartido.

## 5. Qué hace el servidor

**Al conectarse** (después de autenticar al usuario):

1. Borra `presence:disconnect:{userId}`. Si existía, es una reconexión rápida (una recarga): el
   usuario nunca se fue, así que no restaures nada.
2. Send `welcome`.
3. Salvo que sea una reconexión rápida, o que todavía corra una duración (`TTL presence:timer:{userId}`
   mayor que 0): lee `presence:manual:{userId}` (`online` si está vacío) y, salvo que sea `invisible`,
   guárdalo y difunde `presence`.
4. Envía la **foto inicial**: `HGETALL presence:status` como `payload`, con `timerRemainingSeconds` igual al
   `TTL` de la clave del temporizador cuando sea positivo.

**Al recibir `presence:set`** (o la llamada REST):

1. Validate `status`.
2. Si `auto` no es `true`:
   - con `durationMinutes`: `SETEX presence:timer:{userId} <minutos * 60> <valor>` y arranca el temporizador;
   - sin él: `DEL presence:timer:{userId}` y `SET presence:manual:{userId} <status>`.
3. Guarda el estado en `presence:status` y difunde `presence`, con `timerRemainingSeconds` cuando
   haya duración.

**Al cerrarse** un socket: si al usuario no le queda otro abierto (otra pestaña), arranca el periodo de gracia.

## 6. Desconexión y periodo de gracia

Un socket cerrado no significa que el usuario se fue: una recarga, un cambio de ruta que recarga la app o un
corte de red lo cierran y el cliente abre otro un momento después. Marcar al usuario `invisible`
de inmediato haría que todos lo vieran parpadear como desconectado.

1. Cuando se cierra el **último** socket de un usuario, `SETEX presence:disconnect:{userId} <gracia + margen> 1`
   y arranca un temporizador por el periodo de **gracia** (15 segundos es un buen valor).
2. Una conexión nueva de ese usuario borra la clave (ver los pasos de conexión de arriba).
3. Al dispararse el temporizador, si la clave sigue existiendo el usuario no volvió: guarda y difunde
   `invisible`, y borra la clave.

El TTL de la clave es solo una red de seguridad (si el proceso muere, la clave no queda para siempre). Dale un
margen sobre el temporizador: si ambos terminan en el mismo instante, la clave puede haber desaparecido cuando él la busque.

No confíes en que el cliente avise que se va: se cierra la pestaña, se suspende el equipo, se cae la red.
El cierre de la conexión es la única señal que siempre recibes.

## 7. Un servidor mínimo en Node

`npm install ws ioredis` (y `typescript`, `@types/ws` y `@types/node` para los tipos). Guarda
los sockets y los temporizadores en memoria, así que corre como un solo proceso; la sección 4 dice qué cambia con
varios. Ejecútalo con `PRESENCE_GRACE_SECONDS=15 node server.js` (o con `tsx`).

```ts
import { randomBytes } from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import Redis from 'ioredis';
import { WebSocket, WebSocketServer } from 'ws';

const STATUSES = ['online', 'away', 'busy', 'invisible'] as const;
type Status = (typeof STATUSES)[number];

const GRACE_SECONDS = Number(process.env['PRESENCE_GRACE_SECONDS'] ?? 15);
const redis = new Redis(process.env['REDIS_URL'] ?? 'redis://localhost:6379');

const keys = {
  status: 'presence:status', // hash: userId -> último estado, lo que lee la foto inicial
  manual: (id: string) => `presence:manual:${id}`, // el estado que el usuario eligió sin fin
  timer: (id: string) => `presence:timer:${id}`, // valor de una duración; el TTL es el tiempo que queda
  disconnect: (id: string) => `presence:disconnect:${id}`, // periodo de gracia tras cerrarse el último socket
};

const sockets = new Map<string, Set<WebSocket>>(); // userId -> sus sockets abiertos en este proceso
const durationTimers = new Map<string, NodeJS.Timeout>();
const graceTimers = new Map<string, NodeJS.Timeout>();

/** Cambia esto por tu autenticación: devuelve el id del usuario de la petición. */
function authenticate(request: IncomingMessage): string | null {
  const token = new URL(request.url ?? '', 'http://localhost').searchParams.get('token');
  return token === null || token === '' ? null : token; // aquí el token es el id del usuario
}

function broadcast(message: object): void {
  const text = JSON.stringify(message);
  for (const set of sockets.values()) for (const socket of set) socket.send(text);
}

async function setStatus(userId: string, status: Status, remainingSeconds?: number): Promise<void> {
  await redis.hset(keys.status, userId, status);
  broadcast({
    type: 'presence',
    userId,
    status,
    ...(remainingSeconds ? { timerRemainingSeconds: remainingSeconds } : {}),
  });
}

async function sendSnapshot(socket: WebSocket, userId: string): Promise<void> {
  const all = await redis.hgetall(keys.status);
  const remaining = await redis.ttl(keys.timer(userId));
  socket.send(
    JSON.stringify({
      type: 'presence:snapshot',
      payload: Object.entries(all).map(([id, status]) => ({ userId: id, status })),
      ...(remaining > 0 ? { timerRemainingSeconds: remaining } : {}),
    }),
  );
}

async function onConnect(socket: WebSocket, userId: string): Promise<void> {
  // Una reconexión dentro del periodo de gracia es una recarga, no un usuario que se fue.
  clearTimeout(graceTimers.get(userId));
  const wasRefresh = (await redis.del(keys.disconnect(userId))) === 1;

  socket.send(JSON.stringify({ type: 'welcome', userId }));
  if (!wasRefresh && (await redis.ttl(keys.timer(userId))) <= 0) {
    const preference = ((await redis.get(keys.manual(userId))) as Status | null) ?? 'online';
    if (preference !== 'invisible') await setStatus(userId, preference);
  }
  await sendSnapshot(socket, userId);
}

async function onSet(userId: string, message: Record<string, unknown>): Promise<void> {
  const status = message['status'];
  if (!STATUSES.includes(status as Status)) return;
  const minutes = Number(message['durationMinutes']) || 0;

  if (message['auto'] !== true) {
    clearTimeout(durationTimers.get(userId));
    if (minutes > 0) {
      const nonce = randomBytes(8).toString('hex');
      await redis.setex(keys.timer(userId), minutes * 60, nonce);
      durationTimers.set(
        userId,
        setTimeout(async () => {
          if ((await redis.get(keys.timer(userId))) !== nonce) return; // una duración más nueva lo reemplazó
          await redis.del(keys.timer(userId));
          await setStatus(
            userId,
            ((await redis.get(keys.manual(userId))) as Status | null) ?? 'online',
          );
        }, minutes * 60_000),
      );
    } else {
      await redis.del(keys.timer(userId));
      await redis.set(keys.manual(userId), status as Status);
    }
  }
  await setStatus(userId, status as Status, minutes > 0 ? minutes * 60 : undefined);
}

function onClose(socket: WebSocket, userId: string): void {
  const set = sockets.get(userId);
  set?.delete(socket);
  if (set && set.size > 0) return; // otra pestaña del usuario sigue conectada

  sockets.delete(userId);
  void redis.setex(keys.disconnect(userId), GRACE_SECONDS + 5, '1');
  graceTimers.set(
    userId,
    setTimeout(async () => {
      if ((await redis.exists(keys.disconnect(userId))) === 0) return; // volvió
      await redis.del(keys.disconnect(userId));
      await setStatus(userId, 'invisible');
    }, GRACE_SECONDS * 1000),
  );
}

export function startPresenceServer(port: number): WebSocketServer {
  const server = new WebSocketServer({ port, path: '/presence' });
  server.on('connection', (socket, request) => {
    const userId = authenticate(request);
    if (userId === null) return socket.close(4401, 'unauthorized');

    sockets.set(userId, (sockets.get(userId) ?? new Set()).add(socket));
    socket.on('message', (data) => {
      try {
        const message = JSON.parse(data.toString()) as Record<string, unknown>;
        if (message['type'] === 'presence:set') void onSet(userId, message);
      } catch {
        // not JSON: ignored
      }
    });
    socket.on('close', () => onClose(socket, userId));
    void onConnect(socket, userId);
  });
  return server;
}
```

Arráncalo con `startPresenceServer(3000)` y apunta el cliente a `ws://localhost:3000/presence?token=<user id>`.
La función `authenticate` toma el token como id de usuario: cámbiala por la verificación de tu propia
sesión (un JWT, una cookie de sesión) antes de usarlo para algo más que una demostración.

## 8. Compruébalo

1. Abre la aplicación en dos navegadores con usuarios distintos: cada uno aparece en las listas del otro con
   su punto (`mode="presence"` de `sa-avatar`) en cuanto se conecta.
2. Elige `Ocupado` por 15 minutos en uno: el otro lo ve al instante, y el tiempo restante sobrevive a una recarga
   (llega en la foto inicial como `timerRemainingSeconds`).
3. Deja una pestaña sin tocar 5 minutos, u ocúltala: el usuario pasa a `away`; al mover el ratón
   vuelve.
4. Cierra una pestaña: el usuario pasa a `invisible` tras el periodo de gracia. Si en cambio la recargas, nunca ocurre.
