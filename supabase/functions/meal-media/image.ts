import { Image } from "https://deno.land/x/imagescript@1.3.0/mod.ts";
export async function sanitize(bytes: Uint8Array) {
  // Client sends metadata-free PNG. Reject other formats before decoding.
  if (
    bytes.length < 24 || bytes.length > 5 * 1024 * 1024 ||
    ![137, 80, 78, 71, 13, 10, 26, 10].every((v, i) => bytes[i] === v)
  ) throw Error("INVALID_IMAGE");
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const w = view.getUint32(16), h = view.getUint32(20);
  if (!w || !h || w * h > 12000000 || w > 6000 || h > 6000) {
    throw Error("INVALID_IMAGE");
  }
  const image = await Image.decode(bytes);
  if (!(image instanceof Image)) throw Error("INVALID_IMAGE");
  const ratio = Math.min(1, 1600 / Math.max(image.width, image.height));
  image.resize(
    Math.max(1, Math.round(image.width * ratio)),
    Math.max(1, Math.round(image.height * ratio)),
  );
  const detail = await image.encode();
  const small = Math.min(1, 640 / Math.max(image.width, image.height));
  image.resize(
    Math.max(1, Math.round(image.width * small)),
    Math.max(1, Math.round(image.height * small)),
  );
  const feed = await image.encode();
  if (detail.length > 5 * 1024 * 1024 || feed.length > 5 * 1024 * 1024) {
    throw Error("INVALID_IMAGE");
  }
  return { detail, feed };
}
