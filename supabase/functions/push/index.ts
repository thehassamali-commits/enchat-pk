// enchat.pk: sends phone notifications.
//
// Supabase "Database Webhooks" call this function when:
//   * a row is added to `messages`            -> "New message"
//   * a row is added to `friend_requests`     -> "New friend request"
//   * a friend request becomes `accepted`     -> "Friend request accepted"
// The text of a message is NEVER sent: it is end-to-end encrypted and the
// server cannot read it. Notifications only say that something arrived.
//
// Secrets needed (Edge Functions > Secrets):
//   FIREBASE_SERVICE_ACCOUNT  the whole JSON of the Firebase service account
//   WEBHOOK_SECRET            a long random text; the webhooks send it in the
//                             header  x-webhook-secret
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided by Supabase.
// Turn "Verify JWT" OFF for this function (webhooks use our own secret).

import { createClient } from "npm:@supabase/supabase-js@2";
import { JWT } from "npm:google-auth-library@9";

type Row = Record<string, unknown>;

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

const account = JSON.parse(Deno.env.get("FIREBASE_SERVICE_ACCOUNT") ?? "{}");

async function accessToken(): Promise<string> {
  const jwt = new JWT({
    email: account.client_email,
    key: account.private_key,
    scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
  });
  const tokens = await jwt.authorize();
  return tokens.access_token!;
}

function same(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// Who should hear about this change, and what to say.
async function plan(
  table: string,
  type: string,
  record: Row,
  old: Row | null,
): Promise<{ to: string; body: string; data: Record<string, string> } | null> {
  if (table === "messages" && type === "INSERT") {
    const sealed = record.sealed_until as string | null;
    if (sealed && new Date(sealed) > new Date()) return null; // not yet
    const { data } = await supabase
      .from("connections")
      .select("user_a, user_b")
      .eq("id", record.connection_id as string)
      .maybeSingle();
    if (!data) return null;
    const to = data.user_a === record.sender_id ? data.user_b : data.user_a;
    return {
      to,
      body: "New message",
      data: { type: "message", conn: String(record.connection_id) },
    };
  }
  if (table === "friend_requests") {
    const status = record.status as string;
    const before = old?.status as string | undefined;
    if (status === "pending" && (type === "INSERT" || before !== "pending")) {
      return {
        to: record.to_id as string,
        body: "New friend request",
        data: { type: "request" },
      };
    }
    if (type === "UPDATE" && status === "accepted" && before === "pending") {
      return {
        to: record.from_id as string,
        body: "Your friend request was accepted",
        data: { type: "accepted" },
      };
    }
  }
  return null;
}

Deno.serve(async (req) => {
  const secret = Deno.env.get("WEBHOOK_SECRET") ?? "";
  const got = req.headers.get("x-webhook-secret") ?? "";
  if (!secret || !same(secret, got)) {
    return new Response("forbidden", { status: 403 });
  }

  try {
    const payload = await req.json();
    const todo = await plan(
      payload.table,
      payload.type,
      payload.record ?? {},
      payload.old_record ?? null,
    );
    if (!todo) return new Response("nothing to send");

    const { data: rows } = await supabase
      .from("device_tokens")
      .select("token")
      .eq("user_id", todo.to);
    if (!rows || rows.length === 0) return new Response("no devices");

    const bearer = await accessToken();
    const url =
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`;

    for (const { token } of rows) {
      const res = await fetch(url, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${bearer}`,
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: "Enchat", body: todo.body },
            data: todo.data,
            android: {
              priority: "HIGH",
              notification: { tag: todo.data.conn ?? todo.data.type },
            },
          },
        }),
      });
      if (res.status === 404 || res.status === 400) {
        // The phone no longer exists (app removed): forget its token.
        const text = await res.text();
        if (text.includes("UNREGISTERED") || text.includes("INVALID_ARGUMENT")) {
          await supabase.from("device_tokens").delete().eq("token", token);
        }
      }
    }
    return new Response("sent");
  } catch (_) {
    // Never reveal details; the webhook can just retry later.
    return new Response("error", { status: 500 });
  }
});
