import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { execa } from 'execa';
import { expect, it } from 'vitest';

it('ships the repository license and third-party notices in the npm package', async () => {
  const cli = new URL('../', import.meta.url);
  const { stdout } = await execa('npm', ['pack', '--dry-run', '--ignore-scripts', '--json'], {
    cwd: fileURLToPath(cli),
  });
  const [packed] = JSON.parse(stdout) as [{ files: { path: string }[] }];
  const paths = packed.files.map((file) => file.path);
  for (const name of ['LICENSE', 'THIRD_PARTY_NOTICES.md']) {
    expect(paths.includes(name), name).toBe(true);
    expect(await readFile(new URL(name, cli), 'utf8')).toBe(
      await readFile(new URL(`../../${name}`, cli), 'utf8'),
    );
  }
});
