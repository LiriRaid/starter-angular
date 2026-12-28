const SIDE = 512;

/** Una foto recortada al cuadrado del centro y reducida a 512 px, en WebP (o JPG donde no hay WebP). Si no se puede leer, la original. */
export async function squarePhoto(file: File, document: Document): Promise<Blob> {
  try {
    const bitmap = await createImageBitmap(file);
    const side = Math.min(bitmap.width, bitmap.height);
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = Math.min(SIDE, side);
    canvas.getContext('2d')!.drawImage(bitmap, (bitmap.width - side) / 2, (bitmap.height - side) / 2, side, side, 0, 0, canvas.width, canvas.height);
    bitmap.close();
    const written = (type: string) => new Promise<Blob | null>((done) => canvas.toBlob(done, type, 0.85));
    // Quien no sabe crear WebP contesta con PNG, que pesa mucho: entonces JPG.
    let blob = await written('image/webp');
    if (blob?.type !== 'image/webp') blob = await written('image/jpeg');
    return blob ?? file;
  } catch {
    return file;
  }
}
