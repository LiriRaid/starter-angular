/**
 * Edits to `src/index.html`. Every function takes the file's text and returns the new text.
 */

/** The `<link>` that loads Inter, the font of the reference application, exactly as it writes it. */
export const INTER_FONT_LINK =
  '<link href="https://fonts.googleapis.com/css2?family=Inter:wght@100..900&display=swap" rel="stylesheet" />';

/**
 * Loads Inter before the end of the head: the design base sets `font-family: Inter` and the reference
 * application gets the font from Google Fonts. A head that already loads Inter is left alone.
 */
export function addInterFont(text: string): string {
  if (/fonts\.googleapis\.com\/css2\?[^"']*family=Inter/.test(text)) return text;
  const end = text.indexOf('</head>');
  if (end < 0) throw new Error('it has no </head> to add the font to.');
  const eol = text.includes('\r\n') ? '\r\n' : '\n';
  // Insert at the start of the line that holds </head>, indented like the line above it.
  const lineStart = text.lastIndexOf('\n', end) + 1;
  return `${text.slice(0, lineStart)}  ${INTER_FONT_LINK}${eol}${text.slice(lineStart)}`;
}

/** Sets the language of the document: the generated screens are written in it. */
export function setDocumentLanguage(text: string, language: string): string {
  if (!/<html[\s>]/.test(text)) throw new Error('it has no <html> element to set the language of.');
  return /<html[^>]*\slang="[^"]*"/.test(text)
    ? text.replace(/(<html[^>]*\slang=")[^"]*"/, `$1${language}"`)
    : text.replace('<html', `<html lang="${language}"`);
}

/**
 * Adds `lines` at the end of the head, indented like the rest of it, unless the head already has `marker`.
 */
export function addToHead(text: string, marker: string, lines: readonly string[]): string {
  if (text.includes(marker)) return text;
  const end = text.indexOf('</head>');
  if (end < 0) throw new Error('it has no </head> to add to.');
  const eol = text.includes('\r\n') ? '\r\n' : '\n';
  const lineStart = text.lastIndexOf('\n', end) + 1;
  const added = lines.map((line) => `    ${line}${eol}`).join('');
  return `${text.slice(0, lineStart)}${added}${text.slice(lineStart)}`;
}

/** Removes the `<link>` to Google Fonts that `addInterFont` adds, for an app that serves Inter itself. */
export function removeInterFont(text: string): string {
  return text.replace(
    /[ \t]*<link[^>]*fonts\.googleapis\.com\/css2\?[^>]*family=Inter[^>]*>\r?\n?/,
    '',
  );
}
