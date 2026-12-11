// VEL Edge Function: POST /sync
// Flushes offline-queued events (hint usage, scan, 3D interactions).
// Idempotent via client_event_id.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const MAX_EVENTS = 200;

interface IncomingEvent {
  type?: string;
  payload?: Record<string, unknown>;
  client_event_id?: string;
  created_at?: string;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return json({ error: "unauthenticated" }, 401);

  let payload: { session_id?: string; events?: IncomingEvent[] };
  try {
    payload = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  if (!payload.session_id) return json({ error: "session_id_required" }, 400);
  const incoming = Array.isArray(payload.events) ? payload.events.slice(0, MAX_EVENTS) : [];

  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData?.user) return json({ error: "unauthenticated" }, 401);

  const { data: session, error: sessionError } = await admin
    .from("sessions")
    .select("id, user_id, topic, step, hint_count, message_count, completed_at")
    .eq("id", payload.session_id)
    .maybeSingle();

  if (sessionError || !session) return json({ error: "session_not_found" }, 404);
  if (session.user_id !== userData.user.id) return json({ error: "forbidden" }, 403);

  if (incoming.length === 0) return json({ ok: true, inserted: 0, hint_count: session.hint_count });

  const rows = incoming
    .filter((e) => typeof e.type === "string" && e.type.length > 0 && e.type.length <= 64)
    .map((e) => ({
      session_id: session.id,
      type: String(e.type).slice(0, 64),
      payload: typeof e.payload === "object" && e.payload ? e.payload : {},
      client_event_id: e.client_event_id ? String(e.client_event_id).slice(0, 120) : null,
    }));

  const { error: insertError } = await admin
    .from("events")
    .upsert(rows, { onConflict: "session_id,client_event_id", ignoreDuplicates: true });

  if (insertError) return json({ error: "insert_failed", detail: insertError.message }, 500);

  // Hints recorded offline still count toward the current topic total (idempotently).
  const offlineHints = rows.filter((r) => r.type === "hint_used").length;
  let hintCount = session.hint_count;
  if (offlineHints > 0) {
    const { data: allHints } = await admin
      .from("events")
      .select("payload")
      .eq("session_id", session.id)
      .eq("type", "hint_used");

    const topicCount = (allHints ?? []).filter((row) => {
      const p = row.payload as Record<string, unknown> | null;
      return (p?.topic ?? "kampung_naga") === session.topic;
    }).length;

    hintCount = Math.min(3, Math.max(session.hint_count, topicCount));
    const nowIso = new Date().toISOString();
    await admin
      .from("sessions")
      .update({ hint_count: hintCount, last_activity: nowIso })
      .eq("id", session.id);
    await admin.from("session_topics").upsert({
      session_id: session.id,
      topic: session.topic,
      step: session.step,
      hint_count: hintCount,
      message_count: session.message_count,
      completed_at: session.completed_at,
      last_activity: nowIso,
    });
  }

  return json({ ok: true, inserted: rows.length, hint_count: hintCount });
});
