import { eraseOwnedStorage } from "../account-deletion-worker/storage.ts";
const owner = "00000000-0000-4000-8000-000000000001";
function assert(v: unknown) {
  if (!v) throw Error("assert");
}
Deno.test("empty avatar does not skip meal variants during account erasure", async () => {
  let remaining = ["photo-detail.png", "photo-feed.png"];
  const removed: string[] = [];
  await eraseOwnedStorage({
    list: async (bucket) =>
      bucket === "meal-photos"
        ? remaining.map((name) => ({ id: name, name }))
        : [],
    remove: async (bucket, paths) => {
      assert(bucket === "meal-photos");
      removed.push(...paths);
      remaining = [];
    },
  }, owner);
  assert(
    removed.length === 2 &&
      removed.every((path) => path.startsWith(owner + "/")),
  );
});
Deno.test("meal storage failure propagates and retry completes", async () => {
  let fail = true, remaining = true;
  const api = {
    list: async (bucket: string) =>
      bucket === "meal-photos" && remaining
        ? [{ id: "photo", name: "photo-detail.png" }]
        : [],
    remove: async () => {
      if (fail) throw Error("network");
      remaining = false;
    },
  };
  let rejected = false;
  try {
    await eraseOwnedStorage(api, owner);
  } catch {
    rejected = true;
  }
  assert(rejected && remaining);
  fail = false;
  await eraseOwnedStorage(api, owner);
  assert(!remaining);
});
Deno.test("unexpected nested meal object fails closed", async () => {
  let removed = false, rejected = false;
  try {
    await eraseOwnedStorage({
      list: async (bucket) =>
        bucket === "meal-photos"
          ? [{ id: "x", name: "../other/photo.png" }]
          : [],
      remove: async () => {
        removed = true;
      },
    }, owner);
  } catch {
    rejected = true;
  }
  assert(rejected && !removed);
});
