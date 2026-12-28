/**
 * Declares packages in the `allowBuilds` of `pnpm-workspace.yaml` (pnpm 10+): `false` acknowledges a package that ships
 * an install script the project does not need (core-js, which jsPDF brings, only prints a banner), so `pnpm install`
 * does not stop to ask for it. A package already listed keeps its value; a file without `allowBuilds` gets the block.
 */
export function addIgnoredBuilds(text: string, packages: readonly string[]): string {
  const lines = text.replace(/\r\n/g, '\n').split('\n');
  const start = lines.findIndex((line) => /^allowBuilds:\s*$/.test(line));
  const listed = (name: string) =>
    lines.some((line) =>
      new RegExp(`^\\s+'?${name.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&')}'?:`).test(line),
    );
  const missing = packages
    .filter((name) => !listed(name))
    .map((name) => `  ${/^[a-z0-9-]+$/.test(name) ? name : `'${name}'`}: false`);
  if (missing.length === 0) return text;
  if (start < 0) return `${text.trimEnd()}\n\nallowBuilds:\n${missing.join('\n')}\n`;
  let end = start + 1;
  while (end < lines.length && /^\s+\S/.test(lines[end] ?? '')) end++;
  lines.splice(end, 0, ...missing);
  return lines.join('\n');
}
