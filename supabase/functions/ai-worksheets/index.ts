// Fichas geradas por IA para crianças Premium (área do responsável, exige Auth + desbloqueio).
//   GET  /v1/children/:childId/ai-worksheets/status   → vaga do dia, máximo de questões
//   GET  /v1/children/:childId/ai-worksheets/contents?topicId=  → conteúdos da grade do tema
//   POST /v1/children/:childId/ai-worksheets          → { subjectId, topicId, questionCount, clientRequestId,
//                                                        contentId?, details? (texto livre, até 500 caracteres) }
//        gera o RASCUNHO (ainda não chega à criança) e devolve { requestId, mix }
//   GET  /v1/children/:childId/ai-worksheets/drafts/:requestId          → rascunho para rever
//   POST /v1/children/:childId/ai-worksheets/drafts/:requestId/discard → descarta o rascunho (o 1.º do dia não gasta crédito)
//   PUT  /v1/children/:childId/ai-worksheets/drafts/:requestId          → { title, content } corrigido pelo responsável
//   POST /v1/children/:childId/ai-worksheets/drafts/:requestId/publish → { writtenAnswerMode? } cria a ficha e atribui à criança
// O número de questões de cada tipo é sorteado aqui (ponderado pela regra do ano e da disciplina,
// configurável no admin); o Gemini só escreve o conteúdo dessa distribuição.
// Chave: a do admin (app_secret_settings) ou, se faltar, o segredo GEMINI_API_KEY. GEMINI_MODEL é opcional.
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
  PREMIUM_REQUIRED: "As fichas criadas por IA são só para crianças com Premium (ou com plano gratuito, uma ficha de experiência).",
  AI_DAILY_LIMIT_REACHED: "Já usaste as fichas com IA de hoje para esta criança. Tenta amanhã.",
  AI_TRIAL_USED: "Já usaste a ficha de experiência com IA. Com o Premium crias uma por dia para cada criança.",
  REQUEST_NOT_FOUND: "Esta ficha já não está disponível.",
  NOT_EDITABLE: "Esta ficha já foi disponibilizada ou já não pode ser alterada.",
  INVALID_CONTENT: "A ficha tem de ter entre 1 e 12 perguntas, todas com enunciado e, nas de escolha múltipla, opções diferentes e uma resposta certa.",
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
  AI_TRIAL_USED: 403,
  REQUEST_CONFLICT: 409,
  INVALID_REQUEST: 400,
  REQUEST_NOT_FOUND: 404,
  NOT_EDITABLE: 409,
  INVALID_CONTENT: 400,
};

Deno.serve(async (req: Request) => {
  const requestId = crypto.randomUUID();
  const url = new URL(req.url);
  const path = url.pathname
    .replace(/^\/functions\/v1(?=\/)/, "")
    .replace(/^\/ai-worksheets(?=\/|$)/, "");
  const route = /^\/v1\/children\/([^/]+)\/ai-worksheets(?:\/(status|contents)|\/drafts\/([^/]+)(\/publish|\/discard)?)?$/.exec(path);
  const draftId = route?.[3];
  const operation = !route ? "unknown" : route[2] === "status" ? "status" : route[2] === "contents" ? "contents"
    : draftId ? (route[4] === "/discard" ? "draft-discard" : route[4] ? "draft-publish" : req.method === "PUT" ? "draft-save" : "draft-get") : "create";
  const corsPolicy = createCors(req, { methods: "GET, POST, PUT, OPTIONS", parentUnlock: true, retryAfter: false });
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
  const expectedMethod = operation === "create" || operation === "draft-publish" || operation === "draft-discard" ? "POST" : operation === "draft-save" ? "PUT" : "GET";
  if (req.method !== expectedMethod) return fail(405, "METHOD_NOT_ALLOWED");
  const childId = route![1];
  if (!uuid.test(childId) || (draftId !== undefined && !uuid.test(draftId))) return fail(400, "INVALID_REQUEST");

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

    // Corpo JSON (limitado): o pedido de criação é pequeno; a ficha corrigida pode ter até 64 KB.
    const readJson = async (limit: number): Promise<Record<string, unknown> | null> => {
      if (!req.headers.get("content-type")?.includes("application/json")) return null;
      const raw = await req.text();
      if (raw.length > limit) return null;
      try {
        const parsed = JSON.parse(raw);
        return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : null;
      } catch {
        return null;
      }
    };

    // ---- Rascunho: ver, corrigir, disponibilizar ----
    if (draftId) {
      const { data: draft, error: draftError } = await admin.rpc("ai_worksheet_get", { p_actor_id: user.id, p_request_id: draftId });
      if (draftError || !draft) return fail(503, "STORAGE_UNAVAILABLE");
      if (draft.error || draft.childId !== childId) return fail(404, "REQUEST_NOT_FOUND");
      if (operation === "draft-get") return reply(200, draft);
      if (operation === "draft-save") {
        const body = await readJson(65536);
        if (!body || Object.keys(body).some((k) => k !== "title" && k !== "content") || typeof body.title !== "string") {
          return fail(400, "INVALID_REQUEST");
        }
        const { data: max } = await admin.rpc("billing_setting", { p_key: "ai_worksheet_max_questions" });
        let content;
        try {
          content = normalizeGenerated(body.content, null, typeof max === "number" ? max : 12);
        } catch {
          return fail(400, "INVALID_CONTENT");
        }
        const title = body.title.replace(/\s+/g, " ").trim().slice(0, 160);
        if (!title) return fail(400, "INVALID_CONTENT");
        const { data: saved, error: saveError } = await admin.rpc("ai_worksheet_save", {
          p_actor_id: user.id, p_request_id: draftId, p_title: title, p_content: content });
        if (saveError || !saved) return fail(503, "STORAGE_UNAVAILABLE");
        if (saved.error) return fail(statusOf[saved.error] ?? 400, saved.error);
        return reply(200, { requestId: draftId, title, content });
      }
      if (operation === "draft-discard") {
        const { data: discarded, error: discardError } = await admin.rpc("ai_worksheet_discard", {
          p_actor_id: user.id, p_request_id: draftId });
        if (discardError || !discarded) return fail(503, "STORAGE_UNAVAILABLE");
        if (discarded.error) return fail(statusOf[discarded.error] ?? 400, discarded.error);
        return reply(200, { requestId: draftId, refunded: discarded.refunded === true });
      }
      // draft-publish
      const body = (await readJson(1024)) ?? {};
      if (Object.keys(body).some((k) => k !== "writtenAnswerMode") ||
        (body.writtenAnswerMode !== undefined && body.writtenAnswerMode !== "typed" && body.writtenAnswerMode !== "paper")) {
        return fail(400, "INVALID_REQUEST");
      }
      const { data: published, error: publishError } = await admin.rpc("ai_worksheet_publish", {
        p_actor_id: user.id, p_request_id: draftId, p_written_answer_mode: body.writtenAnswerMode ?? "typed" });
      if (publishError || !published) return fail(503, "STORAGE_UNAVAILABLE");
      if (published.error) return fail(statusOf[published.error] ?? 400, published.error);
      return reply(200, { worksheetVersionId: published.worksheetVersionId, assignmentId: published.assignmentId, mix: draft.mix });
    }

    // ---- POST: validar o pedido de criação ----
    const body = await readJson(4096);
    if (!body) return fail(400, "INVALID_REQUEST");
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

    const { data: storedKey } = await admin.rpc("ai_worksheet_api_key");
    const apiKey = (typeof storedKey === "string" && storedKey) || Deno.env.get("GEMINI_API_KEY");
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
      if (res.status === "ready") return reply(200, { requestId: res.requestId, status: "ready", replay: true });
      if (res.status === "succeeded") return reply(200, { requestId: res.requestId, status: "succeeded", worksheetVersionId: res.worksheetVersionId, replay: true });
      return fail(409, res.status === "pending" ? "AI_IN_PROGRESS" : "AI_UNAVAILABLE");
    }
    reserved = res.requestId as string;
    // Se a reserva voltou a sortear (replay não), usa o mix guardado: aqui é o mesmo que acabámos de enviar.

    // ---- Gerar (uma segunda tentativa se o JSON vier fora da distribuição pedida) ----
    // Modelos: o do admin; se faltar, o segredo GEMINI_MODEL; por fim o valor por omissão. Mais o de reserva (admin).
    const { data: configured } = await admin.rpc("ai_worksheet_model");
    const { data: fallbackConfigured } = await admin.rpc("ai_worksheet_fallback_model");
    const model = (typeof configured === "string" && configured) || Deno.env.get("GEMINI_MODEL") || DEFAULT_MODEL;
    const fallbackModel = typeof fallbackConfigured === "string" && fallbackConfigured !== model ? fallbackConfigured : null;
    const prompt = buildPrompt({ subject: subject.name, topic: topic.name, year: child.school_year, mix, content: contentName, details: cleanDetails });
    // Novas tentativas como no admin, mas com orçamento curto (o responsável está à espera). Com modelo de reserva:
    // 2 tentativas no principal e 2 na reserva (a quota é por modelo); sem reserva, 4 no principal.
    // Repete em erros temporários (500/502/503/504, falta de ligação) e em respostas fora da distribuição pedida;
    // quota (429) ou modelo inexistente (404) passam logo ao modelo seguinte.
    const RETRY_DELAYS_MS = [4000, 10000, 20000];
    const DEADLINE = Date.now() + 120_000;
    const plan = fallbackModel ? [model, model, fallbackModel, fallbackModel] : [model, model, model, model];
    let content;
    let lastError = "";
    let usedModel = model;
    let retries = 0;
    for (let i = 0; i < plan.length && !content; i++) {
      const left = DEADLINE - Date.now();
      if (left < 15_000) break;
      usedModel = plan[i];
      try {
        content = normalizeGenerated(
          await callGemini(prompt, { apiKey, model: usedModel, timeoutMs: Math.min(45_000, left - 2_000) }), mix);
      } catch (e) {
        lastError = (e as Error).message;
        const status = e instanceof GeminiError ? e.status : -1;
        const temporary = status === 0 || [500, 502, 503, 504].includes(status);
        const switchModel = status === 429 || status === 404;
        const invalidOutput = !(e instanceof GeminiError);
        console.warn(JSON.stringify({ requestId, code: "AI_ATTEMPT_FAILED", model: usedModel, attempt: i + 1, status, detail: lastError.slice(0, 120) }));
        if (!temporary && !switchModel && !invalidOutput) break; // chave, bloqueio: não insistir
        const next = plan[i + 1];
        if (next === undefined) break;
        if (switchModel && next === usedModel) {
          const j = plan.findIndex((m, k) => k > i && m !== usedModel);
          if (j < 0) break;
          i = j - 1; // salta as tentativas restantes do modelo sem quota
          continue;
        }
        if (temporary && next === usedModel) {
          await new Promise((r) => setTimeout(r, Math.min(RETRY_DELAYS_MS[Math.min(retries, 2)], Math.max(0, DEADLINE - Date.now() - 15_000))));
          retries++;
        }
      }
    }
    if (content) console.log(JSON.stringify({ requestId, code: "AI_GENERATED", model: usedModel }));
    if (!content) {
      await admin.rpc("ai_worksheet_fail", { p_request_id: reserved, p_error: lastError });
      console.error(JSON.stringify({ requestId, code: "AI_GENERATION_FAILED", detail: lastError.slice(0, 300) }));
      return fail(502, "AI_UNAVAILABLE");
    }

    const date = new Intl.DateTimeFormat("pt-PT", { day: "2-digit", month: "2-digit", timeZone: "Europe/Lisbon" }).format(new Date());
    const title = `${topic.name} — ficha IA ${date}`.slice(0, 160);
    const { data: done, error: readyError } = await admin.rpc("ai_worksheet_ready", {
      p_request_id: reserved, p_title: title, p_content: content,
    });
    if (readyError || !done || done.error) {
      await admin.rpc("ai_worksheet_fail", { p_request_id: reserved, p_error: done?.error ?? readyError?.message ?? "ready" });
      return fail(502, "AI_UNAVAILABLE");
    }
    // A ficha só chega à criança depois de o responsável a rever e disponibilizar.
    return reply(201, { requestId: reserved, status: "ready", mix });
  } catch (e) {
    console.error(JSON.stringify({ requestId, code: "INTERNAL_ERROR", detail: (e as Error).message?.slice(0, 300) }));
    if (reserved && admin) await admin.rpc("ai_worksheet_fail", { p_request_id: reserved, p_error: "internal" }).catch(() => {});
    return fail(500, "INTERNAL_ERROR");
  }
});
