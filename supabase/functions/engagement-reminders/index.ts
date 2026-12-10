import { createClient } from "npm:@supabase/supabase-js@2";
import { sendPushToFamily } from "../_shared/push.ts";

// Chamada pelo pg_cron (via pg_net) com o cabeçalho x-cron-secret. Decide no SQL
// (engagement_reminder_plan) quem avisar e envia o push «lembrete_montar_ficha».
// Corpo opcional: { "dryRun": true } só devolve contagens; { "force": true } ignora hora/interruptor;
// { "testFamilyId": "<uuid>" } envia já o lembrete só a essa família (ignora regras e intervalo).
const encoder = new TextEncoder();
const equal = (a: string, b: string) => {
  const x = encoder.encode(a), y = encoder.encode(b);
  let diff = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return diff === 0;
};
const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
  });

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json(405, { error: "METHOD_NOT_ALLOWED" });
  const expected = Deno.env.get("CRON_SECRET");
  const received = req.headers.get("x-cron-secret") ?? "";
  if (!expected || !equal(received, expected)) return json(401, { error: "UNAUTHORIZED" });
  const projectUrl = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!projectUrl || !key) return json(503, { error: "SERVICE_NOT_CONFIGURED" });
  let body: { dryRun?: boolean; force?: boolean; testFamilyId?: string } = {};
  try {
    body = await req.json();
  } catch { /* corpo vazio */ }
  try {
    const admin = createClient(projectUrl, key, {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    });
    if (typeof body.testFamilyId === "string") {
      if (!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(body.testFamilyId)) {
        return json(400, { error: "INVALID_REQUEST" });
      }
      const result = await sendPushToFamily(admin, body.testFamilyId, "lembrete_montar_ficha", {
        title: "Há fichas à espera das crianças?",
        body: "Monta a de hoje em 1 minuto.",
        data: { route: "prepare" },
      }, { dedupeKey: `engagement-test:${body.testFamilyId}:${Date.now()}` });
      return json(200, { test: true, ...result });
    }
    const { data: plan, error } = await admin.rpc("engagement_reminder_plan", {
      p_ignore_hour: body.force === true,
    });
    if (error || !plan) return json(503, { error: "STORAGE_UNAVAILABLE" });
    const families: { familyId: string; childNames: string[] }[] = plan.families ?? [];
    if (!plan.runNow || body.dryRun === true) {
      return json(200, { runNow: plan.runNow, dryRun: body.dryRun === true, candidates: families.length });
    }
    const day = new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Lisbon" }).format(new Date());
    let sent = 0, skipped = 0;
    for (const family of families) {
      const names = family.childNames ?? [];
      const message = names.length === 1
        ? { title: `${names[0]} tem uma ficha à espera?`, body: "Monta a de hoje em 1 minuto." }
        : { title: "Há fichas à espera das crianças?", body: "Monta a de hoje em 1 minuto." };
      const result = await sendPushToFamily(admin, family.familyId, "lembrete_montar_ficha", {
        ...message,
        data: { route: "prepare" },
      }, {
        // Partilhado pelos adultos da família e por dia: bloqueia reenvios no mesmo dia.
        dedupeKey: `engagement:${family.familyId}:${day}`,
        minInterval: `${plan.minIntervalHours} hours`,
      });
      sent += result.sent;
      skipped += result.skipped;
    }
    return json(200, { runNow: true, candidates: families.length, sent, skipped });
  } catch {
    return json(500, { error: "INTERNAL_ERROR" });
  }
});
