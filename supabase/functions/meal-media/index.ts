import { createClient } from "npm:@supabase/supabase-js@2.57.4";
import { sanitize } from "./image.ts";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization,apikey,content-type,x-client-info",
  "Access-Control-Allow-Methods": "POST,OPTIONS",
};
const url = Deno.env.get("SUPABASE_URL")!,
  key = Deno.env.get("SUPABASE_ANON_KEY")!;
const service = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false },
});
const bucket = service.storage.from("meal-photos");
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const reply = (value: unknown, status = 200) =>
  new Response(JSON.stringify(value), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
async function cleanup() {
  const { data, error } = await service.rpc("meal_media_cleanup");
  if (error) throw error;
  if (data?.length) {
    const r = await bucket.remove(data);
    if (r.error) throw r.error;
    const ack = await service.rpc("meal_media_cleanup", { p_done: data });
    if (ack.error) throw ack.error;
  }
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return reply({ error: "METHOD" }, 405);
  try {
    const authorization = req.headers.get("Authorization") ?? "";
    const client = createClient(url, key, {
      global: {
        headers: authorization.startsWith("Bearer ey")
          ? { Authorization: authorization }
          : {},
      },
      auth: { persistSession: false },
    });
    if (req.headers.get("content-type")?.startsWith("image/png")) {
      const { data: { user }, error } = await client.auth.getUser();
      if (error || !user) return reply({ error: "AUTH" }, 401);
      const id = new URL(req.url).searchParams.get("id");
      if (!id || !uuid.test(id)) return reply({ error: "INVALID_IMAGE" }, 400);
      // Bound the stream before allocating/decoding (Content-Length is untrusted).
      const reader = req.body?.getReader();
      if (!reader) throw Error("EMPTY");
      let size = 0;
      const parts: Uint8Array[] = [];
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        size += value.length;
        if (size > 5242880) {
          await reader.cancel();
          throw Error("LIMIT");
        }
        parts.push(value);
      }
      const bytes = new Uint8Array(size);
      let offset = 0;
      for (const part of parts) {
        bytes.set(part, offset);
        offset += part.length;
      }
      const images = await sanitize(bytes);
      // Register first; staged records are invisible and age out on cleanup.
      const registration = await service.rpc("meal_media_register", {
        p_user: user.id,
        p_id: id,
        p_bytes: images.detail.length,
      });
      if (registration.error) throw registration.error;
      for (const [variant, content] of Object.entries(images)) {
        const uploaded = await bucket.upload(
          `${user.id}/${id}-${variant}.png`,
          content,
          { contentType: "image/png", upsert: false },
        );
        if (
          uploaded.error &&
          !["409", "400"].includes(
            String((uploaded.error as { statusCode?: string }).statusCode),
          )
        ) throw uploaded.error;
        // Verify exact stored payload on retries; never silently accept conflicting bytes.
        const stored = await bucket.download(`${user.id}/${id}-${variant}.png`);
        if (stored.error) throw stored.error;
        const actual = new Uint8Array(await stored.data.arrayBuffer());
        if (
          actual.length !== content.length ||
          actual.some((v, i) => v !== content[i])
        ) throw Error("CONFLICT");
      }
      const ready = await service.rpc("meal_media_ready", {
        p_user: user.id,
        p_id: id,
      });
      if (ready.error) throw ready.error;
      return reply({ id });
    }
    const body = await req.json();
    const cleanupToken = Deno.env.get("MEAL_CLEANUP_TOKEN");
    if (
      body.action === "cleanup" && cleanupToken &&
      authorization === `Bearer ${cleanupToken}`
    ) {
      await cleanup();
      return reply({ ok: true });
    }
    if (body.action === "image") {
      const r = await client.rpc("meal_community", {
        p_action: "image",
        p_data: { id: body.id, size: body.size, moderation: body.moderation === true },
      });
      if (r.error) throw r.error;
      // Authorize as the caller before resolving either private object path.
      const authorized = r.data;
      if (
        !authorized || typeof body.id !== "string" || !uuid.test(body.id) ||
        authorized.id !== body.id.toLowerCase() ||
        typeof authorized.post_id !== "string" || !uuid.test(authorized.post_id)
      ) throw Error("INVALID_IMAGE");
      const { data: image, error } = await service.from("meal_post_images")
        .select("feed_path,detail_path")
        .eq("id", authorized.id)
        .eq("post_id", authorized.post_id)
        .eq("ready", true)
        .single();
      if (error || !image) throw Error("IMAGE_UNAVAILABLE");
      const feed = body.size === "feed";
      const path = feed ? image.feed_path : image.detail_path;
      if (
        typeof path !== "string" || !uuid.test(path.split("/")[0]) ||
        path.slice(36) !== "/" + authorized.id + (feed ? "-feed.png" : "-detail.png")
      ) throw Error("INVALID_PATH");
      const file = await bucket.download(path);
      if (file.error) throw file.error;
      return new Response(file.data, {
        headers: {
          ...cors,
          // functions_client 2.6.x only decodes octet-stream into Uint8List.
          "Content-Type": "application/octet-stream",
          "Cache-Control": "private, no-store",
        },
      });
    }
    const { data: { user }, error } = await client.auth.getUser();
    if (error || !user) return reply({ error: "AUTH" }, 401);
    if (body.action === "prepare") {
      const p = await client.from("profiles").select(
        "neis_office_code,neis_school_code",
      ).eq("id", user.id).single();
      if (p.error) throw p.error;
      const office = p.data.neis_office_code, school = p.data.neis_school_code;
      if (!office || !school) throw Error("SCHOOL_REQUIRED");
      const endpoint = new URL(`${url}/functions/v1/neis`);
      endpoint.search = new URLSearchParams({
        action: "school",
        office,
        school,
      }).toString();
      const response = await fetch(endpoint, {
        headers: { apikey: key },
        signal: AbortSignal.timeout(12000),
      });
      if (!response.ok) throw Error("SCHOOL_UNAVAILABLE");
      const rows = (await response.json()).rows;
      const row = rows?.find((r: Record<string, string>) =>
        r.ATPT_OFCDC_SC_CODE === office && r.SD_SCHUL_CODE === school
      );
      if (!row?.SCHUL_NM) throw Error("SCHOOL_UNAVAILABLE");
      const saved = await service.rpc("meal_school_resolve", {
        p_user: user.id,
        p_office: office,
        p_school: school,
        p_name: row.SCHUL_NM,
      });
      if (saved.error) throw saved.error;
      return reply({ ready: true });
    }
    if (body.action === "cleanup") {
      await cleanup();
      return reply({ ok: true });
    }
    return reply({ error: "INVALID_ACTION" }, 400);
  } catch {
    return reply({ error: "MEAL_MEDIA_UNAVAILABLE" }, 400);
  }
});
