import { Image } from "https://deno.land/x/imagescript@1.3.0/mod.ts";
import { sanitize } from "./image.ts";
function assert(v: unknown) {
  if (!v) throw Error("assert");
}
Deno.test("reject fake MIME, truncated, oversized and decompression dimensions", async () => {
  for (
    const b of [
      new Uint8Array(50),
      new Uint8Array(5242881),
      new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]),
    ]
  ) {
    let failed = false;
    try {
      await sanitize(b);
    } catch {
      failed = true;
    }
    assert(failed);
  }
  const bytes = new Uint8Array(30);
  bytes.set([137, 80, 78, 71, 13, 10, 26, 10]);
  const d = new DataView(bytes.buffer);
  d.setUint32(16, 999999);
  d.setUint32(20, 999999);
  let failed = false;
  try {
    await sanitize(bytes);
  } catch {
    failed = true;
  }
  assert(failed);
});
Deno.test("reencode produces bounded proportional feed and detail", async () => {
  const input = new Image(2000, 1000);
  input.fill(0xFFCC44FF);
  const r = await sanitize(await input.encode());
  const detail = await Image.decode(r.detail),
    feed = await Image.decode(r.feed);
  assert(detail.width === 1600 && detail.height === 800);
  assert(feed.width === 640 && feed.height === 320);
});
Deno.test("PNG metadata removed on server encoding", async () => {
  const input = new Image(20, 20);
  input.fill(0xFFCC44FF);
  const b = await input.encode();
  // Plaintext metadata must not survive pixel decoding/re-encoding.
  const payload = new TextEncoder().encode(
    "GPSLocation\0private-test-location",
  );
  const crc = (data: Uint8Array) => {
    let c = 0xffffffff;
    for (const v of data) {
      c ^= v;
      for (let k = 0; k < 8; k++) c = (c >>> 1) ^ ((c & 1) ? 0xedb88320 : 0);
    }
    return (c ^ 0xffffffff) >>> 0;
  };
  const chunk = new Uint8Array(payload.length + 12);
  new DataView(chunk.buffer).setUint32(0, payload.length);
  chunk.set(new TextEncoder().encode("tEXt"), 4);
  chunk.set(payload, 8);
  new DataView(chunk.buffer).setUint32(
    chunk.length - 4,
    crc(chunk.slice(4, -4)),
  );
  const withMeta = new Uint8Array(b.length + chunk.length);
  withMeta.set(b.slice(0, 33));
  withMeta.set(chunk, 33);
  withMeta.set(b.slice(33), 33 + chunk.length);
  const result = await sanitize(withMeta);
  assert(
    !new TextDecoder().decode(result.detail).includes("private-test-location"),
  );
});
