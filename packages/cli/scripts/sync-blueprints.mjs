// Stages the blueprints and their distribution notices before tests and as the last build step.
import { cp, rm } from 'node:fs/promises';
import { URL, fileURLToPath } from 'node:url';

const source = fileURLToPath(new URL('../../../blueprints/', import.meta.url));
const target = fileURLToPath(new URL('../blueprints/', import.meta.url));

await rm(target, { recursive: true, force: true });
await cp(source, target, { recursive: true });
for (const name of ['LICENSE', 'THIRD_PARTY_NOTICES.md']) {
  await cp(new URL(`../../../${name}`, import.meta.url), new URL(`../${name}`, import.meta.url));
}
