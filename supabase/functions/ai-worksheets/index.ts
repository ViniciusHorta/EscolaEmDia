// Fichas geradas por IA para crianças Premium (área do responsável, exige Auth + desbloqueio).
//   GET  /v1/children/:childId/ai-worksheets/status   → vaga do dia, máximo de questões
//   GET  /v1/children/:childId/ai-worksheets/contents?topicId=  → conteúdos da grade do tema
//   POST /v1/children/:childId/ai-worksheets          → { subjectId, topicId, questionCount, clientRequestId,
//                                                        contentId?, details? (texto livre, até 500 caracteres) }
// O número de questões de cada tipo é sorteado aqui (ponderado pela regra do ano e da disciplina,
// configurável no admin); o Gemini só escreve o conteúdo dessa distribuição.
// Segredos: GEMINI_API_KEY (obrigatório), GEMINI_MODEL (opcional).
import { createClient } from "npm:@supabase/supabase-js@2";
import { createCors } from "../_shared/cors.ts";
import { checkParentUnlock } from "../_shared/parent_unlock.ts";
import {
  buildPrompt,
  callGemini,
  GeminiError,
  type Mix,
  type MixRule,
  normalizeGenerated,
  sampleMix,
  sanitizeDetails,
} from "../_shared/ai_worksheet.ts";

const uuid = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const DEFAULT_MODEL = "gemini-3.8-flash";
const messages: Record<string, string> = {
  AUTH_REQUIRED: "A tua sessão terminou. Entra novamente na conta.",
  PARENT_LOCKED: "Desbloqueia a área do responsável para continuar.",
  EMAIL_NOT_CONFIRMED: "Confirma o teu e-mail antes de continuar.",
  CHILD_NOT_FOUND: "Este perfil não está disponível.",
  PREMIUM_REQUIRED: "As fichas criadas por IA são só para crianças com Premium.",
  AI_DAILY_LIMIT_REACHED: "Já criaste uma ficha com IA hoje para esta criança. Tenta amanhã.",
  AI_IN_PROGRESS: "A ficha ainda está a ser criada. Aguarda um momento.",
  AI_UNAVAILABLE: "Não foi possível criar a ficha agora. Tenta novamente daqui a pouco; a vaga de hoje não foi gasta.",
  REQUEST_CONFLICT: "Este pedido já foi usado para outra ficha.",
  INVALID_REQUEST: "Verifica os dados do pedido.",
  STORAGE_UNAVAILABLE: "Não foi possível aceder às fichas. Tenta novamente.",
  CORS_NOT_CONFIGURED: "A configuração de acesso está temporariamente indisponível.",
  ORIGIN_NOT_ALLOWED: "Origem não autorizada.",
  ROUTE_NOT_FOUND: "Endereço não encontrado.",
  METHOD_NOT_ALLOWED: "Método não permitido.",
  INTERNAL_ERROR: "Não foi possível concluir o pedido. Tenta novamente.",
};
const statusOf: Record<string, number> = {
  CHILD_NOT_FOUND: 404,
  PREMIUM_REQUIRED: 403,
  AI_DAILY_LIMIT_REACHED: 429,
  REQUEST_CONFLICT: 409,
  INVALID_REQUEST: 400,
};

Deno.serve(async (req: Request) => {
  const requestId = crypto.randomUUID();
  const url = new URL(req.url);
  const path = url.pathname
    .replace(/^\/functions\/v1(?=\/)/, "")
    .replace(/^\/ai-worksheets(?=\/|$)/, "");
  const route = /^\/v1\/children\/([^/]+)\/ai-worksheets(\/status|\/contents)?$/.exec(path);
  const operation = !route ? "unknown" : route[2] === "/status" ? "status" : route[2] === "/contents" ? "contents" : "create";
  const corsPolicy = createCors(req, { methods: "GET, POST, OPTIONS", parentUnlock: true, retryAfter: false });
  const reply = (status: number, body: unknown, code?: string) => {
    console.info(JSON.stringify({ requestId, domain: "ai-worksheets", operation, status, ...(code ? { code } : {}) }));
    return new Response(JSON.stringify(body), {
      status,
      headers: { ...corsPolicy.headers, "Content-Type": "application/json", "Cache-Control": "no-store", "X-Request-Id": requestId },
    });
  };
  const fail = (status: number, code: string) =>
    reply(status, { error: { code, message: messages[code] ?? messages.INTERNAL_ERROR, requestId } }, code);

  if (!corsPolicy.configured) return fail(503, "CORS_NOT_CONFIGURED");
  if (!corsPolicy.allowed) return fail(403, "ORIGIN_NOT_ALLOWED");
  if (corsPolicy.preflightResponse) return corsPolicy.preflightResponse;
  if (operation === "unknown") return fail(404, "ROUTE_NOT_FOUND");
  if (req.method !== (operation === "create" ? "POST" : "GET")) return fail(405, "METHOD_NOT_ALLOWED");
  const childId = route![1];
  if (!uuid.test(childId)) return fail(400, "INVALID_REQUEST");

  let reserved: string | undefined;
  const admin = (() => {
    const projectUrl = Deno.env.get("SUPABASE_URL"), key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    return projectUrl && key
      ? createClient(projectUrl, key, { auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false } })
      : null;
  })();
  if (!admin) return fail(503, "STORAGE_UNAVAILABLE");
  try {
    const token = /^Bearer (\S+)$/i.exec(req.headers.get("authorization") ?? "")?.[1];
    if (!token) return fail(401, "AUTH_REQUIRED");
    const { data: { user }, error: authError } = await admin.auth.getUser(token);
    if (authError || !user) return fail(401, "AUTH_REQUIRED");
    if (!user.email_confirmed_at) return fail(403, "EMAIL_NOT_CONFIRMED");
    const locked = await checkParentUnlock(admin, req, token, user.id);
    if (locked) return fail(locked.status, locked.code);

    if (operation === "status") {
      const { data, error } = await admin.rpc("ai_worksheet_status", { p_actor_id: user.id, p_child_id: childId });
      if (error || !data) return fail(503, "STORAGE_UNAVAILABLE");
      if (data.error) return fail(statusOf[data.error] ?? 400, data.error);
      return reply(200, data);
    }

    if (operation === "contents") {
      const topicParam = url.searchParams.get("topicId") ?? "";
      if (!uuid.test(topicParam)) return fail(400, "INVALID_REQUEST");
      const { data: access, error: accessError } = await admin.rpc("ai_worksheet_status", { p_actor_id: user.id, p_child_id: childId });
      if (accessError || !access) return fail(503, "STORAGE_UNAVAILABLE");
      if (access.error) return fail(statusOf[access.error] ?? 400, access.error);
      const { data, error } = await admin.from("topic_contents").select("id,name,semester")
        .eq("topic_id", topicParam).order("position").order("name").limit(100);
      if (error) return fail(503, "STORAGE_UNAVAILABLE");
      return reply(200, { items: (data ?? []).map((c) => ({ id: c.id, name: c.name, semester: c.semester })) });
    }

    // ---- POST: validar o pedido ----
    if (!req.headers.get("content-type")?.includes("application/json")) return fail(400, "INVALID_REQUEST");
    const raw = await req.text();
    if (raw.length > 4096) return fail(400, "INVALID_REQUEST");
    let body: Record<string, unknown>;
    try {
      body = JSON.parse(raw);
    } catch {
      return fail(400, "INVALID_REQUEST");
    }
    const { subjectId, topicId, questionCount, clientRequestId, contentId, details } = body ?? {};
    if (
      !body || typeof body !== "object" || Array.isArray(body) ||
      Object.keys(body).some((k) => !["subjectId", "topicId", "questionCount", "clientRequestId", "contentId", "details"].includes(k)) ||
      (contentId != null && (typeof contentId !== "string" || !uuid.test(contentId))) ||
      (details != null && (typeof details !== "string" || details.length > 1000)) ||
      typeof subjectId !== "string" || !uuid.test(subjectId) ||
      typeof topicId !== "string" || !uuid.test(topicId) ||
      typeof clientRequestId !== "string" || !uuid.test(clientRequestId) ||
      !Number.isInteger(questionCount) || (questionCount as number) < 1 || (questionCount as number) > 50
    ) return fail(400, "INVALID_REQUEST");
    const count = questionCount as number;
    const cleanDetails = sanitizeDetails(details);

    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) {
      console.error(JSON.stringify({ requestId, code: "GEMINI_API_KEY_MISSING" }));
      return fail(503, "AI_UNAVAILABLE");
    }

    // ---- Ano da criança, nomes e regra de mistura (a reserva volta a validar tudo) ----
    const { data: child } = await admin.from("children").select("school_year").eq("id", childId).maybeSingle();
    const { data: subject } = await admin.from("subjects").select("name").eq("id", subjectId).maybeSingle();
    const { data: topic } = await admin.from("topics").select("name").eq("id", topicId).maybeSingle();
    if (!child || !subject || !topic) return fail(404, "CHILD_NOT_FOUND");
    let contentName: string | null = null;
    if (typeof contentId === "string") {
      const { data: content } = await admin.from("topic_contents").select("name").eq("id", contentId).eq("topic_id", topicId).maybeSingle();
      if (!content) return fail(400, "INVALID_REQUEST");
      contentName = content.name;
    }
    const { data: rule, error: ruleError } = await admin.rpc("ai_mix_rule", { p_school_year: child.school_year, p_subject_id: subjectId });
    if (ruleError || !rule) return fail(503, "STORAGE_UNAVAILABLE");
    let mix: Mix;
    try {
      mix = sampleMix(rule as MixRule, count);
    } catch {
      return fail(503, "STORAGE_UNAVAILABLE");
    }

    // ---- Reserva da vaga do dia ----
    const { data: res, error: reserveError } = await admin.rpc("ai_worksheet_reserve", {
      p_actor_id: user.id, p_child_id: childId, p_subject_id: subjectId, p_topic_id: topicId,
      p_question_count: count, p_mix: mix, p_request_id: clientRequestId,
      p_content_id: typeof contentId === "string" ? contentId : null, p_details: cleanDetails || null,
    });
    if (reserveError || !res) return fail(503, "STORAGE_UNAVAILABLE");
    if (res.error) return fail(statusOf[res.error] ?? 400, res.error);
    if (res.replay) {
      return res.status === "succeeded"
        ? reply(200, { worksheetVersionId: res.worksheetVersionId, replay: true })
        : fail(409, res.status === "pending" ? "AI_IN_PROGRESS" : "AI_UNAVAILABLE");
    }
    reserved = res.requestId as string;
    // Se a reserva voltou a sortear (replay não), usa o mix guardado: aqui é o mesmo que acabámos de enviar.

    // ---- Gerar (uma segunda tentativa se o JSON vier fora da distribuição pedida) ----
    const model = Deno.env.get("GEMINI_MODEL") || DEFAULT_MODEL;
    const prompt = buildPrompt({ subject: subject.name, topic: topic.name, year: child.school_year, mix, content: contentName, details: cleanDetails });
    let content;
    let lastError = "";
    for (let attempt = 0; attempt < 2 && !content; attempt++) {
      try {
        content = normalizeGenerated(await callGemini(prompt, { apiKey, model }), mix);
      } catch (e) {
        lastError = (e as Error).message;
        if (e instanceof GeminiError && e.status !== 500 && e.status !== 503) break; // quota, chave, bloqueio: não insistir
      }
    }
    if (!content) {
      await admin.rpc("ai_worksheet_fail", { p_request_id: reserved, p_error: lastError });
      console.error(JSON.stringify({ requestId, code: "AI_GENERATION_FAILED", detail: lastError.slice(0, 300) }));
      return fail(502, "AI_UNAVAILABLE");
    }

    const date = new Intl.DateTimeFormat("pt-PT", { day: "2-digit", month: "2-digit", timeZone: "Europe/Lisbon" }).format(new Date());
    const title = `${topic.name} — ficha IA ${date}`.slice(0, 160);
    const { data: done, error: completeError } = await admin.rpc("ai_worksheet_complete", {
      p_request_id: reserved, p_title: title, p_content: content,
    });
    if (completeError || !done || done.error) {
      await admin.rpc("ai_worksheet_fail", { p_request_id: reserved, p_error: done?.error ?? completeError?.message ?? "complete" });
      return fail(502, "AI_UNAVAILABLE");
    }
    return reply(201, { worksheetVersionId: done.worksheetVersionId, worksheetId: done.worksheetId, assignmentId: done.assignmentId, mix });
  } catch (e) {
    console.error(JSON.stringify({ requestId, code: "INTERNAL_ERROR", detail: (e as Error).message?.slice(0, 300) }));
    if (reserved && admin) await admin.rpc("ai_worksheet_fail", { p_request_id: reserved, p_error: "internal" }).catch(() => {});
    return fail(500, "INTERNAL_ERROR");
  }
});
