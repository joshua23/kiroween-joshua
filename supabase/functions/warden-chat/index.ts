// warden-chat: gives WARD a voice through DeepSeek, inside guardrails.
// Secrets come only from the function environment:
//   DEEPSEEK_API_KEY, DEEPSEEK_MODEL (optional, default below),
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (injected by Supabase).
// Player text and keys are never logged.

import { createClient } from "npm:@supabase/supabase-js@2";
import {
  buildMessages,
  fallbackLine,
  parseRequest,
  RATE_LIMIT,
  RATE_WINDOW_MS,
  validateReply,
} from "./guards.ts";

const DEEPSEEK_URL = "https://api.deepseek.com/chat/completions";
const TIMEOUT_MS = 6000;

const ALLOWED_ORIGINS = (Deno.env.get("ALLOWED_ORIGINS") ?? "*").split(",").map((s) => s.trim());

function cors(req: Request): Record<string, string> {
  const origin = req.headers.get("Origin") ?? "";
  const allow = ALLOWED_ORIGINS.includes("*") ? "*" : (ALLOWED_ORIGINS.includes(origin) ? origin : ALLOWED_ORIGINS[0]);
  return {
    "Access-Control-Allow-Origin": allow,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

function json(req: Request, status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors(req), "Content-Type": "application/json" },
  });
}

export async function callDeepSeek(
  messages: { role: string; content: string }[],
  fetchImpl: typeof fetch = fetch,
): Promise<string | null> {
  const key = Deno.env.get("DEEPSEEK_API_KEY");
  if (!key) return null;
  const model = Deno.env.get("DEEPSEEK_MODEL") ?? "deepseek-chat";
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), TIMEOUT_MS);
  try {
    const res = await fetchImpl(DEEPSEEK_URL, {
      method: "POST",
      signal: ctrl.signal,
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${key}` },
      body: JSON.stringify({ model, messages, max_tokens: 120, temperature: 1.1, stream: false }),
    });
    if (!res.ok) return null;
    const data = await res.json();
    return data?.choices?.[0]?.message?.content ?? null;
  } catch {
    return null;
  } finally {
    clearTimeout(timer);
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(req) });
  if (req.method !== "POST") return json(req, 405, { error: "method" });

  const auth = req.headers.get("Authorization") ?? "";
  const token = auth.startsWith("Bearer ") ? auth.slice(7) : "";
  if (!token) return json(req, 401, { error: "auth" });

  const url = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

  const { data: userData, error: userErr } = await admin.auth.getUser(token);
  const userId = userData?.user?.id;
  if (userErr || !userId) return json(req, 401, { error: "auth" });

  let body: unknown;
  try {
    body = await req.json();
  } catch {
    return json(req, 400, { error: "body" });
  }
  const parsed = parseRequest(body);
  if (!parsed) return json(req, 400, { error: "body" });

  const since = new Date(Date.now() - RATE_WINDOW_MS).toISOString();
  const { count, error: countErr } = await admin
    .from("warden_rate")
    .select("id", { count: "exact", head: true })
    .eq("user_id", userId)
    .gt("ts", since);
  if (countErr) return json(req, 200, { line: fallbackLine(parsed.level, parsed.locale), fallback: true });
  if ((count ?? 0) >= RATE_LIMIT) return json(req, 429, { error: "rate" });
  await admin.from("warden_rate").insert({ user_id: userId });

  const reply = validateReply(await callDeepSeek(buildMessages(parsed)));
  if (!reply) return json(req, 200, { line: fallbackLine(parsed.level, parsed.locale), fallback: true });
  return json(req, 200, { line: reply, fallback: false });
});
