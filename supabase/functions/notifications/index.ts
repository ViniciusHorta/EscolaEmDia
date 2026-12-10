import { createCors } from "../_shared/cors.ts";
import { isPushCategory, PUSH_CATEGORIES } from "../_shared/push.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

// Rotas do app (responsável autenticado):
//   PUT    /v1/notifications/device        { token, platform }  regista o dispositivo
//   DELETE /v1/notifications/device        { token }            remove o dispositivo
//   GET    /v1/notifications/preferences                        lista categorias
//   PUT    /v1/notifications/preferences   { category, enabled } liga/desliga categoria
// O envio em si não é exposto: é feito por sendPushToFamily nas funções que geram eventos.
const messages: Record<string, string> = {
  AUTH_REQUIRED: "A tua sessão terminou. Entra novamente na conta.",
  EMAIL_NOT_CONFIRMED: "Confirma o teu e-mail antes de continuar.",
  INVALID_REQUEST: "O pedido é inválido.",
  SERVICE_NOT_CONFIGURED: "As notificações estão temporariamente indisponíveis.",
  STORAGE_UNAVAILABLE: "Não foi possível guardar as notificações. Tenta novamente.",
  CORS_NOT_CONFIGURED: "A configuração de acesso está temporariamente indisponível.",
  ORIGIN_NOT_ALLOWED: "Origem não autorizada.",
  ROUTE_NOT_FOUND: "Endereço não encontrado.",
  METHOD_NOT_ALLOWED: "Método não permitido.",
  INTERNAL_ERROR: "Não foi possível concluir o pedido. Tenta novamente.",
};

Deno.serve(async (req: Request) => {
  const requestId = crypto.randomUUID();
  const corsPolicy = createCors(req, { methods: "GET, PUT, DELETE, OPTIONS" });
  const path = new URL(req.url).pathname
    .replace(/^\/functions\/v1(?=\/)/, "")
    .replace(/^\/notifications(?=\/|$)/, "");
  const operation = path === "/v1/notifications/device"
    ? "device"
    : path === "/v1/notifications/preferences"
    ? "preferences"
    : "unknown";
  const reply = (status: number, data: unknown, code?: string) => {
    console.info(JSON.stringify({
      requestId,
      domain: "notifications",
      operation,
      status,
      ...(code ? { code } : {}),
    }));
    return new Response(JSON.stringify(data), {
      status,
      headers: {
        ...corsPolicy.headers,
        "Content-Type": "application/json",
        "Cache-Control": "no-store",
        "X-Request-Id": requestId,
      },
    });
  };
  const fail = (status: number, code: string) =>
    reply(status, {
      error: { code, message: messages[code] ?? messages.INTERNAL_ERROR, requestId },
    }, code);

  if (!corsPolicy.configured) return fail(503, "CORS_NOT_CONFIGURED");
  if (!corsPolicy.allowed) return fail(403, "ORIGIN_NOT_ALLOWED");
  if (corsPolicy.preflightResponse) return corsPolicy.preflightResponse;
  if (operation === "unknown") return fail(404, "ROUTE_NOT_FOUND");
  const allowed = operation === "device" ? ["PUT", "DELETE"] : ["GET", "PUT"];
  if (!allowed.includes(req.method)) return fail(405, "METHOD_NOT_ALLOWED");

  try {
    const projectUrl = Deno.env.get("SUPABASE_URL");
    const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!projectUrl || !key) return fail(503, "SERVICE_NOT_CONFIGURED");
    const token = /^Bearer (\S+)$/i.exec(req.headers.get("authorization") ?? "")?.[1];
    if (!token) return fail(401, "AUTH_REQUIRED");
    const admin = createClient(projectUrl, key, {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    });
    const { data: { user }, error: authError } = await admin.auth.getUser(token);
    if (authError || !user) return fail(401, "AUTH_REQUIRED");
    if (!user.email_confirmed_at) return fail(403, "EMAIL_NOT_CONFIRMED");

    if (operation === "preferences" && req.method === "GET") {
      const { data, error } = await admin.rpc("notification_get_preferences", {
        p_user_id: user.id,
      });
      if (error) return fail(500, "STORAGE_UNAVAILABLE");
      const saved = new Map((data ?? []).map((r: any) => [r.category, r.enabled]));
      return reply(200, {
        preferences: PUSH_CATEGORIES.map((category) => ({
          category,
          enabled: saved.get(category) ?? true,
        })),
      });
    }

    const raw = await req.text();
    if (raw.length > 8192) return fail(400, "INVALID_REQUEST");
    let body: any;
    try {
      body = JSON.parse(raw);
    } catch {
      return fail(400, "INVALID_REQUEST");
    }
    const validToken = typeof body?.token === "string" &&
      body.token.length >= 20 && body.token.length <= 4096;

    if (operation === "device" && req.method === "PUT") {
      if (!validToken || !["android", "ios"].includes(body.platform)) {
        return fail(400, "INVALID_REQUEST");
      }
      const { error } = await admin.rpc("notification_register_device", {
        p_user_id: user.id,
        p_token: body.token,
        p_platform: body.platform,
      });
      return error ? fail(500, "STORAGE_UNAVAILABLE") : reply(200, { ok: true });
    }
    if (operation === "device") {
      if (!validToken) return fail(400, "INVALID_REQUEST");
      const { error } = await admin.rpc("notification_unregister_device", {
        p_user_id: user.id,
        p_token: body.token,
      });
      return error ? fail(500, "STORAGE_UNAVAILABLE") : reply(200, { ok: true });
    }
    // preferences PUT
    if (!isPushCategory(body?.category) || typeof body?.enabled !== "boolean") {
      return fail(400, "INVALID_REQUEST");
    }
    const { error } = await admin.rpc("notification_set_preference", {
      p_user_id: user.id,
      p_category: body.category,
      p_enabled: body.enabled,
    });
    return error ? fail(500, "STORAGE_UNAVAILABLE") : reply(200, { ok: true });
  } catch {
    return fail(500, "INTERNAL_ERROR");
  }
});
