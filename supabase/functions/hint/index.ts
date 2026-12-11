// VEL Edge Function: POST /hint
// Graded hints per Polya step & topic. Never reveals the final answer.
// Mirrored inside the Flutter app so hints work offline too.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { resolveTopic } from "../_shared/topics.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const MAX_HINTS = 3;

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

  let payload: { session_id?: string; step?: number; topic?: string };
  try {
    payload = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  if (!payload.session_id) return json({ error: "session_id_required" }, 400);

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

  const topic = resolveTopic(payload.topic ?? session.topic);
  const step = Math.min(4, Math.max(1, Number(payload.step ?? session.step)));
  const ladder = topic.hintLadder[step];
  const level = Math.min(ladder.length, Math.max(1, session.hint_count + 1));
  const hint = ladder[level - 1];

  const nextCount = Math.min(MAX_HINTS, session.hint_count + 1);
  const nowIso = new Date().toISOString();

  await admin.from("messages").insert({
    session_id: session.id,
    role: "tutor",
    content: hint,
    step,
    topic: topic.id,
    kind: "hint",
  });

  await admin.from("events").insert({
    session_id: session.id,
    type: "hint_used",
    payload: { topic: topic.id, step, level },
  });

  await admin
    .from("sessions")
    .update({ hint_count: nextCount, last_activity: nowIso })
    .eq("id", session.id);

  await admin.from("session_topics").upsert({
    session_id: session.id,
    topic: topic.id,
    step: session.step,
    hint_count: nextCount,
    message_count: session.message_count,
    completed_at: session.completed_at,
    last_activity: nowIso,
  });

  return json({
    hint,
    topic: topic.id,
    step,
    level,
    hint_count: nextCount,
    remaining: Math.max(0, MAX_HINTS - nextCount),
  });
});
