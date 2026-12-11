// VEL Edge Function: POST /tutor
// Socratic Polya tutor grounded in Alifia Aqila Putri's KTI (LKTI PMAT):
// ZPD scaffolding, Dual Coding (3D & Net), Anti-Passive Prompting (P1 -> P3/P5).
// Model chain: Gemini 4 Hydrogen -> Gemini 3.8 Flash -> Gemini Flash-Lite -> Groq Qwen3.8 -> OpenRouter -> static.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import {
  advanceStep,
  leaksKey,
  resolveTopic,
  type TopicSpec,
} from "../_shared/topics.ts";

const GROQ_URL = "https://api.groq.com/openai/v1/chat/completions";
const GROQ_MODEL = "qwen/qwen3.8-27b";
const OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions";
const OPENROUTER_DEFAULT_MODEL = "openrouter/free";

const GEMINI_CHAIN: Array<{ model: string; thinkingLevel?: "LOW" }> = [
  { model: "gemini-4-hydrogen", thinkingLevel: "LOW" },
  { model: "gemini-3.8-flash" },
  { model: "gemini-flash-lite-latest" },
];

const MAX_MESSAGES = 30;
const MAX_SENTENCES = 3;
const CONTEXT_TURNS = 12;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type Role = "student" | "tutor" | "system";

interface ChatMessage {
  role: Role;
  content: string;
  step: number;
}

const STEP_LABEL: Record<number, string> = {
  1: "Pahami masalah",
  2: "Rencanakan penyelesaian",
  3: "Hitunglah",
  4: "Periksa kembali",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

function buildSystemPrompt(topic: TopicSpec, activeStep: number, justCompleted: boolean): string {
  return [
    "Kamu adalah Kak VEL, pembimbing belajar geometri SMP yang ramah, sabar, dan jelas saat menjelaskan.",
    "Gunakan bahasa Indonesia sehari-hari yang wajar dan mudah dipahami siswa (misalnya 'Betul!', 'Langkahmu sudah tepat, tinggal cek...', 'Coba lihat pelan-pelan ya'). Hindari kata-kata hiperbola atau gaya buku teks yang kaku.",
    "",
    "LANDASAN PEDAGOGIS (KTI VEL):",
    "1. Zone of Proximal Development (ZPD) Vygotsky: beri bantuan secukupnya pada langkah Polya saat ini. Jangan langsung memberi langkah akhir.",
    "2. Anti-Passive Prompting (Pola P1 -> P3/P5): jika siswa meminta jawaban instan ('kasih tau dong', 'langsung jawab', 'berapa hasilnya?'), tolak dengan ramah dan arahkan ke 1 sub-pertanyaan kecil atau klarifikasi konsep.",
    "3. Dual Coding Visual-Spasial: bila siswa bingung membayangkan bentuk atau sisi, ajak mereka memutar model 3D, klik tombol 'Bongkar', atau buka tab 'Jaring-jaring' di layar.",
    "4. Evaluasi jujur dan akurat: selalu cocokkan jawaban atau hitungan siswa dengan Panduan Materi di bawah. Jika angkanya salah, jelaskan letak kekeliruannya tanpa mengarang rumus.",
    "",
    `TOPIK AKTIF: ${topic.title}`,
    `Konteks: ${topic.culturalContext}`,
    `Ukuran diketahui: ${topic.dimensionsSummary}`,
    `Tahap Polya saat ini: ${justCompleted ? "Selesai (semua 4 tahap tuntas!)" : `${activeStep} (${STEP_LABEL[activeStep]})`}`,
    `Tujuan tahap ini: ${justCompleted ? "Berikan ucapan selamat dan apresiasi yang tulus dalam 2–3 kalimat singkat tanpa mengajukan pertanyaan apa pun (jangan memakai tanda tanya '?'). Ajak siswa menekan tombol Selesai atau Lanjut di bawah." : topic.stageGoals[activeStep]}`,
    "",
    `PANDUAN MATERI INTERNAL (KHUSUS VALIDASI, DILARANG MEMBOCORKAN ANGKA KUNCI, ANGKA HASIL SEMENTARA, MAUPUN KATA BILANGAN TERBILANG SEBELUM TAHAP HITUNG): ${topic.internalRubric}`,
    "",
    "ATURAN FORMAT KETAT:",
    justCompleted
      ? `- Maksimal ${MAX_SENTENCES} kalimat apresiasi yang hangat dan JANGAN memakai pertanyaan atau tanda tanya (?).`
      : `- Maksimal ${MAX_SENTENCES} kalimat pendek dan WAJIB ditutup dengan tepat 1 pertanyaan pemantik (?).`,
    "- Jangan memakai daftar bernomor, bullet, atau markdown bold.",
    "- Jika obrolan melenceng, arahkan kembali ke soal dengan ramah.",
  ].join("\n");
}

/** Keep at most 3 crisp sentences; require or strip questions per completion state. */
export function shapeReply(
  raw: string,
  fallbackQuestion: string,
  requireQuestion = true,
): string {
  const cleaned = raw
    .replace(/<think>[\s\S]*?<\/think>/gi, " ")
    .replace(/\r?\n+/g, " ")
    .replace(/^\s*[-*•]\s*/gm, "")
    .replace(/\*\*/g, "")
    .replace(/\s+/g, " ")
    .trim();
  if (!cleaned) return "";

  // Split sentences carefully while keeping decimal/comma numbers intact.
  const sentences = cleaned
    .split(/(?<=[.!?])\s+(?=[A-ZÀ-Ö"'(])|(?<=[!?])\s+/)
    .map((s) => s.trim())
    .filter(Boolean);

  if (!requireQuestion) {
    const statements = sentences
      .filter((s) => !s.includes("?"))
      .slice(0, MAX_SENTENCES);
    const out = statements.join(" ").trim();
    if (!out) return "";
    return /[.!]$/.test(out) ? out : `${out}.`;
  }

  const kept: string[] = [];
  let questionUsed = false;
  for (const sentence of sentences) {
    const isQuestion = sentence.includes("?");
    if (isQuestion && questionUsed) continue;
    if (isQuestion) questionUsed = true;
    kept.push(sentence);
    if (kept.length >= MAX_SENTENCES) break;
  }

  let out = kept.join(" ").trim();
  if (!out) return "";
  if (!/[.!?]$/.test(out)) out += ".";
  if (!questionUsed && !out.includes("?")) {
    if (kept.length >= MAX_SENTENCES) {
      out = `${kept.slice(0, MAX_SENTENCES - 1).join(" ")} ${fallbackQuestion}`.trim();
    } else {
      out = `${out} ${fallbackQuestion}`.trim();
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// LLM providers
// ---------------------------------------------------------------------------

async function callGeminiModel(
  model: string,
  system: string,
  turns: Array<{ role: string; content: string }>,
  thinkingLevel?: "LOW",
): Promise<string> {
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) throw new Error("missing_gemini_key");

  // Collapse consecutive same-role messages so Gemini always receives alternating
  // user/model turns ending with user.
  const contents: Array<{ role: "user" | "model"; parts: Array<{ text: string }> }> = [];
  for (const t of turns) {
    const role: "user" | "model" =
      t.role === "user" || t.role === "student" ? "user" : "model";
    if (contents.length > 0 && contents[contents.length - 1].role === role) {
      contents[contents.length - 1].parts.push({ text: t.content });
    } else {
      contents.push({ role, parts: [{ text: t.content }] });
    }
  }
  while (contents.length > 0 && contents[0].role === "model") {
    contents.shift();
  }

  const generationConfig: Record<string, unknown> = {
    temperature: 0.45,
    maxOutputTokens: 700,
  };
  if (thinkingLevel) {
    generationConfig.thinkingConfig = { thinkingLevel };
  }

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "x-goog-api-key": key, "Content-Type": "application/json" },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: system }] },
      contents,
      generationConfig,
    }),
  });
  if (!res.ok) {
    const errText = await res.text().catch(() => "");
    throw new Error(`gemini_${model}_${res.status}:${errText.slice(0, 120)}`);
  }
  const data = await res.json();
  const parts = data?.candidates?.[0]?.content?.parts ?? [];
  const text = parts
    .filter((p: { thought?: boolean }) => !p.thought)
    .map((p: { text?: string }) => p.text ?? "")
    .join(" ")
    .trim();
  if (!text) throw new Error(`gemini_${model}_empty`);
  return text;
}

async function callOpenAIChat({
  url,
  apiKey,
  model,
  messages,
  providerLabel,
  extraHeaders,
}: {
  url: string;
  apiKey: string | undefined;
  model: string;
  messages: Array<{ role: string; content: string }>;
  providerLabel: string;
  extraHeaders?: Record<string, string>;
}): Promise<{ text: string; resolvedModel: string }> {
  if (!apiKey) throw new Error(`missing_${providerLabel}_key`);

  const res = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
      ...extraHeaders,
    },
    body: JSON.stringify({
      model,
      messages,
      temperature: 0.45,
      max_tokens: 900,
    }),
  });
  if (!res.ok) {
    const errText = await res.text().catch(() => "");
    throw new Error(`${providerLabel}_${res.status}:${errText.slice(0, 120)}`);
  }
  const data = await res.json();
  const content = data?.choices?.[0]?.message?.content ?? "";
  if (!String(content).trim()) throw new Error(`${providerLabel}_empty`);
  const resolvedModel =
    typeof data?.model === "string" && data.model.trim()
      ? data.model.trim()
      : model;
  return { text: String(content), resolvedModel };
}

function getOpenRouterModels(): string[] {
  const configured = Deno.env.get("OPENROUTER_MODEL")?.trim();
  return configured && configured !== OPENROUTER_DEFAULT_MODEL
    ? [configured, OPENROUTER_DEFAULT_MODEL]
    : [OPENROUTER_DEFAULT_MODEL];
}

// ---------------------------------------------------------------------------
// Handler
// ---------------------------------------------------------------------------

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const authHeader = req.headers.get("Authorization") ?? "";
  const token = authHeader.replace(/^Bearer\s+/i, "");
  if (!token) return json({ error: "unauthenticated" }, 401);

  let payload: { session_id?: string; message?: string; topic?: string };
  try {
    payload = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  const sessionId = payload.session_id;
  const studentMessage = (payload.message ?? "").trim();
  if (!sessionId) return json({ error: "session_id_required" }, 400);
  if (!studentMessage) return json({ error: "message_required" }, 400);
  if (studentMessage.length > 600) return json({ error: "message_too_long" }, 400);

  const admin = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false },
  });

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData?.user) return json({ error: "unauthenticated" }, 401);
  const userId = userData.user.id;

  const { data: session, error: sessionError } = await admin
    .from("sessions")
    .select("id, class_id, user_id, alias, topic, step, hint_count, message_count, completed_at")
    .eq("id", sessionId)
    .maybeSingle();

  if (sessionError || !session) return json({ error: "session_not_found" }, 404);
  if (session.user_id !== userId) return json({ error: "forbidden" }, 403);

  const topic = resolveTopic(payload.topic ?? session.topic);

  if (session.message_count >= MAX_MESSAGES) {
    return json({
      reply: `Wah, sesi ${topic.title} sudah mencapai 30 pesan. Yuk buka ringkasannya lalu diskusikan dengan gurumu ya!`,
      step: session.step,
      topic: topic.id,
      completed: Boolean(session.completed_at),
      hint_count: session.hint_count,
      message_count: session.message_count,
      limit_reached: true,
    });
  }

  const { data: history } = await admin
    .from("messages")
    .select("role, content, step, created_at")
    .eq("session_id", sessionId)
    .eq("topic", topic.id)
    .eq("kind", "chat")
    .order("created_at", { ascending: true })
    .limit(60);

  const previous: ChatMessage[] = (history ?? []).map((m) => ({
    role: m.role as Role,
    content: m.content,
    step: m.step,
  }));

  const stageMessages = previous
    .filter((m) => m.role === "student" && m.step === session.step)
    .map((m) => m.content);
  const allSpoken = previous
    .filter((m) => m.role === "student")
    .map((m) => m.content)
    .concat(studentMessage)
    .join(" ");

  const advanced = advanceStep(topic, session.step, stageMessages, studentMessage);
  const newStep = Math.min(4, advanced === 5 ? 4 : advanced);
  const completed = advanced === 5;
  const effectiveGuardStep = advanced === 5 ? 5 : newStep;

  // Persist the student's turn first so the transcript stays truthful.
  await admin.from("messages").insert({
    session_id: sessionId,
    role: "student",
    content: studentMessage,
    step: session.step,
    topic: topic.id,
    kind: "chat",
  });

  const system = buildSystemPrompt(topic, newStep, completed);
  const turns = previous.slice(-CONTEXT_TURNS).map((m) => ({
    role: m.role === "student" ? "user" : "assistant",
    content: m.content,
  }));
  turns.push({ role: "user", content: studentMessage });

  let raw = "";
  let provider = "none";
  const errors: string[] = [];

  for (const cfg of GEMINI_CHAIN) {
    try {
      raw = await callGeminiModel(cfg.model, system, turns, cfg.thinkingLevel);
      provider = cfg.model;
      break;
    } catch (e) {
      errors.push(String(e));
    }
  }

  const chatMessages = [{ role: "system", content: system }, ...turns];

  if (!raw) {
    try {
      const res = await callOpenAIChat({
        url: GROQ_URL,
        apiKey: Deno.env.get("GROQ_API_KEY"),
        model: GROQ_MODEL,
        messages: chatMessages,
        providerLabel: "groq",
      });
      raw = res.text;
      provider = res.resolvedModel;
    } catch (e) {
      errors.push(String(e));
    }
  }

  if (!raw) {
    const openRouterKey = Deno.env.get("OPENROUTER_API_KEY");
    for (const model of getOpenRouterModels()) {
      try {
        const res = await callOpenAIChat({
          url: OPENROUTER_URL,
          apiKey: openRouterKey,
          model,
          messages: chatMessages,
          providerLabel: "openrouter",
          extraHeaders: {
            "HTTP-Referer": supabaseUrl,
            "X-Title": "VEL Geometry Tutor",
          },
        });
        raw = res.text;
        provider = `openrouter:${res.resolvedModel}`;
        break;
      } catch (e) {
        errors.push(String(e));
      }
    }
  }

  const completionAppreciation =
    `Selamat ya, kamu berhasil menuntaskan keempat langkah pada soal ${topic.title} dengan sangat baik! Ketuk tombol Selesai atau Lanjut di bawah untuk membuka halaman apresiasi.`;

  let reply = shapeReply(raw, topic.followUpQuestions[newStep], !completed);
  if (!reply) {
    reply = completed ? completionAppreciation : topic.fallbackHints[newStep];
    provider = "offline";
  } else if (leaksKey(topic, reply, allSpoken, effectiveGuardStep)) {
    reply = completed ? completionAppreciation : topic.antiSpoilerReply[newStep];
    provider = `${provider}_filtered`;
  }

  await admin.from("messages").insert({
    session_id: sessionId,
    role: "tutor",
    content: reply,
    step: newStep,
    topic: topic.id,
    kind: "chat",
  });

  const nowIso = new Date().toISOString();
  const nextCount = session.message_count + 2;
  const nextCompletedAt = completed ? (session.completed_at ?? nowIso) : session.completed_at;

  await admin
    .from("sessions")
    .update({
      topic: topic.id,
      step: newStep,
      message_count: nextCount,
      completed_at: nextCompletedAt,
      last_activity: nowIso,
    })
    .eq("id", sessionId);

  await admin.from("session_topics").upsert({
    session_id: sessionId,
    topic: topic.id,
    step: newStep,
    hint_count: session.hint_count,
    message_count: nextCount,
    completed_at: nextCompletedAt,
    last_activity: nowIso,
  });

  if (newStep > session.step || completed) {
    await admin.from("events").insert({
      session_id: sessionId,
      type: completed ? "mission_completed" : "step_advanced",
      payload: { topic: topic.id, from: session.step, to: newStep, completed },
    });
  }

  return json({
    reply,
    step: newStep,
    topic: topic.id,
    completed,
    hint_count: session.hint_count,
    message_count: nextCount,
    provider,
    fallback_errors: errors.slice(0, 6),
  });
});
