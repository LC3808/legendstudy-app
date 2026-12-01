import { deliverNotifications, type Ports } from "./worker.ts";
function assert(v: unknown) {
  if (!v) throw Error("assertion failed");
}
const event = {
  request_id: "id",
  deadline: "2026-12-01T00:00:00Z",
  state: "ERASED",
  error_code: null,
  claim_token: "token-1",
};
function fixture() {
  const calls: { name: string; args: Record<string, unknown> }[] = [];
  const sent: unknown[] = [];
  const p = {
    rpc: async (name: string, args: Record<string, unknown>) => {
      calls.push({ name, args });
      return name.endsWith("notifications_v2") ? [event] : null;
    },
    notify: async (e: unknown) => {
      sent.push(e);
    },
  } as unknown as Ports;
  return { p, calls, sent };
}
Deno.test("v2 exact sink payload excludes token; success ACK carries token", async () => {
  const f = fixture();
  assert(await deliverNotifications(f.p));
  assert(
    JSON.stringify(f.sent[0]) ===
      JSON.stringify({
        request_id: event.request_id,
        deadline: event.deadline,
        state: event.state,
        error_code: null,
      }),
  );
  assert(
    f.calls[1].args.p_token === "token-1" &&
      f.calls[1].name === "account_deletion_notification_ack_v2",
  );
});
Deno.test("sink failure never ACKs", async () => {
  const f = fixture();
  f.p.notify = async () => {
    throw Error("sink");
  };
  assert(!await deliverNotifications(f.p));
  assert(f.calls.length === 1);
});
Deno.test("ACK failure remains retryable without immediate repeat", async () => {
  const f = fixture();
  const rpc = f.p.rpc;
  f.p.rpc = async (n, a) => {
    if (n.includes("ack_v2")) throw Error("db");
    return rpc(n, a);
  };
  assert(!await deliverNotifications(f.p));
  assert(f.sent.length === 1);
});
Deno.test("A16 new Worker old DB / failed DB install: no unsafe legacy fallback", async () => {
  const f = fixture();
  f.p.rpc = async (n, a) => {
    f.calls.push({ name: n, args: a });
    throw Error("PGRST202");
  };
  assert(!await deliverNotifications(f.p));
  assert(f.sent.length === 0 && f.calls.length === 1);
});
Deno.test("A16 paused DB / failed Worker rollout consumes no deliveries", async () => {
  const f = fixture();
  f.p.rpc = async () => [];
  assert(await deliverNotifications(f.p));
  assert(f.sent.length === 0);
});
Deno.test("missing token is not delivered or acknowledged", async () => {
  const f = fixture();
  f.p.rpc = async () => [{ ...event, claim_token: undefined }];
  assert(!await deliverNotifications(f.p));
  assert(f.sent.length === 0);
});
Deno.test("unknown response is not empty success", async () => {
  const f = fixture();
  f.p.rpc = async () => null;
  assert(!await deliverNotifications(f.p));
});
Deno.test("each claimed event retains its own ACK token", async () => {
  const f = fixture();
  const rpc = f.p.rpc;
  f.p.rpc = async (n, a) =>
    n.endsWith("notifications_v2")
      ? [event, { ...event, request_id: "id2", claim_token: "token-2" }]
      : rpc(n, a);
  assert(await deliverNotifications(f.p));
  assert(f.calls.map((c) => c.args.p_token).join(",") === "token-1,token-2");
});

Deno.test("sink JSON serialization preserves legacy key order and strips internal extras", async () => {
  const f = fixture();
  const legacy = {
    state: "ERASED",
    deadline: event.deadline,
    error_code: null,
    request_id: "id",
  };
  const rpc = f.p.rpc;
  f.p.rpc = async (n, a) =>
    n.endsWith("notifications_v2")
      ? [{ ...legacy, claim_token: "secret-token", internal_revision: 99 }]
      : rpc(n, a);
  assert(await deliverNotifications(f.p));
  assert(JSON.stringify(f.sent[0]) === JSON.stringify(legacy));
});

Deno.test("production v38 benefit diagnostic aggregates survive token ACK integration", async () => {
  const { dispatch } = await import("./worker.ts");
  const { BenefitFailure, RemoteFailure } = await import(
    "./benefit-diagnostics.ts"
  );
  const p = {
    rpc: async (name: string) =>
      name === "account_benefit_candidates" ? ["synthetic"] : [],
    checkpointManifest: async () => {},
    claimVerifiedBenefit: async () => {
      throw new BenefitFailure("CLAIM", new RemoteFailure(400, "23514"));
    },
  } as unknown as Ports;
  const result = await dispatch(p);
  assert(result.benefits.attempted === 1 && result.benefits.failed === 1);
  assert(result.benefits.failures.CLAIM_HTTP_400_23514 === 1);
  assert(result.notification_retryable === 0);
});
