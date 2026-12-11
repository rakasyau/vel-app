// VEL Edge Function: POST /summary
// Returns the canonical solution breakdown + cultural reflection for the active topic.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { resolveTopic } from "../_shared/topics.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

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

  let payload: { session_id?: string; topic?: string };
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
    .select("id, user_id, alias, topic, step, hint_count, message_count, completed_at, last_activity")
    .eq("id", payload.session_id)
    .maybeSingle();

  if (sessionError || !session) return json({ error: "session_not_found" }, 404);
  if (session.user_id !== userData.user.id) return json({ error: "forbidden" }, 403);

  const topic = resolveTopic(payload.topic ?? session.topic);
  const reflection =
    topic.reflections[(session.hint_count + session.step) % topic.reflections.length];

  return json({
    session_id: session.id,
    alias: session.alias,
    topic: topic.id,
    title: topic.title,
    shape_name: topic.shapeName,
    unit: topic.unit,
    step: session.step,
    completed: Boolean(session.completed_at),
    completed_at: session.completed_at,
    hint_count: session.hint_count,
    message_count: session.message_count,
    figures: {
      roofArea: topic.answerArea,
      totalArea: topic.answerArea,
    },
    breakdown: topic.breakdown,
    reflection,
  });
});
