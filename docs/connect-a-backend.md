# Connect a backend

Starter Angular generates the frontend. No backend, provider or key comes with it: every screen opens on sample data, and you connect what you already use, whether that is an API of your own in any language or a hosted service with its SDK.

## How the data is wired

Each domain (orders, products, customers, chat, mail, account...) has three files side by side:

| File                             | What it is                                                                        |
| -------------------------------- | --------------------------------------------------------------------------------- |
| `customers.service.ts`           | The contract the screens use: an abstract class with the types it returns         |
| `in-memory-customers.service.ts` | The sample data, which reacts to what you do until you reload                     |
| `http-customers.service.ts`      | The same contract over HTTP; its comment names the endpoints and what they return |

`src/app/app.config.ts` starts with `provideSampleData()`. The screens never know which version is behind.

## With an API of your own

1. Open the `http-*.ts` file of a domain and read its comment: it lists the endpoints it calls.
2. Offer those endpoints, or change the paths and the shape there to match the ones you have.
3. Add that domain after the sample data. The rest keeps working on the samples:

   ```ts
   provideSampleData(),
   { provide: CustomersService, useClass: HttpCustomersService },
   ```

4. When every domain is connected, replace both lines with `provideHttpData()`, also in `src/app/data.providers.ts`.

The calls go to the same domain as the application (`/api/...`). In the storefront, the address of an API elsewhere goes in `src/app/core/http/api-request.ts`; the pages that are prerendered need it complete.

## Skeleton hints

While a backoffice screen loads, its skeleton is the real view with invisible filler in place of each text. To measure like what is coming, your session response can carry `skeletonHints`: one object per screen (`orders`, `products`, `customers`, `users`, `roles`, `permissions`, `conversations`, `mail`, `metrics`, `notifications`). It is optional and it never holds data:

| Key                              | Value                                                                                                                                                                 |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rows` (the name of a list)      | how many rows it has                                                                                                                                                  |
| `rows:0:name` (list, row, field) | the shape of a text: the length of each word in hundredths of an em, separated by spaces (dots stay dots): `"310 420"`. A single number, its total length, also works |
| `rows:0:total`                   | the number itself, for figures                                                                                                                                        |
| `rows:0:published`               | `1` or `0`                                                                                                                                                            |

Send the first 30 rows of each list. The exact lists and fields are in `src/app/sample-skeleton-hints.ts` of the generated project, which builds this answer from the sample data. A screen without hints draws its sample rows. What a screen has already loaded is remembered in memory, as shapes, until sign-out.

### The thread of a conversation or an email

The session cannot know which thread will be opened, but the list can, and it arrives first. So each row of the chat list (`ChatSummary`) and of the inbox (`MailThreadSummary`) may carry `shape`: its last 20 messages, oldest first, with measures and never the text. The screen draws the same bubbles that will arrive, on their side and with their height.

| Field    | Chat                                       | Mail                                                               |
| -------- | ------------------------------------------ | ------------------------------------------------------------------ |
| `from`   | `visitor`, `support`, `note` or `event`    | `in`, `out` or `note`                                              |
| `kind`   | `text`, `image`, `file` or `event`         | `text`, or `design` for an email with its own design               |
| `text`   | the shape of each paragraph: `["310 420"]` | the same; `""` is a blank line                                     |
| `lines`  | how many paragraphs, used without `text`   | the same                                                           |
| `author` | in a note, the shape of who wrote it       | the shape of who replied or wrote the note                         |
| `at`     | when it was sent                           | when it was sent                                                   |
| the rest | `quote`: whether it answers another one    | `subject` (a shape), `automatic` and `files` (how many it carries) |

A shape is the one of the table above: the length of each word in hundredths of an em, here with the regular weight (400) of the font. `orders`, how many orders the person has, draws their card. All of it is optional: without `shape` the screen uses the one from the last time that thread was opened, or its last message from the list.

`chatShapes` (`src/app/shared/inbox/thread-shape.ts`) and `mailShapes` (`src/app/features/mail/mail-shape.ts`) build it for the sample data: they are the reference for your API.

## With a hosted service and its SDK

Write a class that fulfils the contract and call the SDK inside. Nothing else changes, because the screens only know the contract. For example, the newsletter of the storefront:

```ts
import { Injectable } from '@angular/core';

import { NewsletterService } from '@shared/newsletter/newsletter.service';

@Injectable()
export class MyNewsletterService extends NewsletterService {
  override async subscribe(email: string): Promise<void> {
    // Call the SDK of your provider here. If it fails, throw an Error with the text the visitor should read.
    await myProvider.saveSubscriber({ email });
  }
}
```

```ts
provideSampleData(),
{ provide: NewsletterService, useClass: MyNewsletterService },
```

The sign-in is one more contract: `SessionSource` in the backoffice (`src/app/core/session`) and `AccountService` in the storefront (`src/app/shared/account`).

## The backoffice and the storefront together

They are two applications. They share data when both are connected to the same backend: the design saved in the appearance editor is what the storefront reads through `StoreDocumentSource`, and the products and orders are the same on both sides.
