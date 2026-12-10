import { type FcmMessage, fcmConfigured, sendFcm } from "./fcm.ts";

// Categorias válidas. Uma categoria nova (ex.: lembrete_montar_ficha) acrescenta-se aqui.
export const PUSH_CATEGORIES = [
  "ficha_concluida",
  "revisoes_pendentes",
  "lembrete_montar_ficha",
] as const;
export type PushCategory = (typeof PUSH_CATEGORIES)[number];
export const isPushCategory = (value: unknown): value is PushCategory =>
  typeof value === "string" && (PUSH_CATEGORIES as readonly string[]).includes(value);

type PushOptions = {
  // Evita repetir o mesmo envio (ex.: `attempt:<id>`).
  dedupeKey?: string;
  // Intervalo mínimo entre envios da categoria ao mesmo responsável (ex.: "3 days").
  minInterval?: string;
};

// Envia push a todos os responsáveis ativos da família que não desativaram a categoria.
// Nunca lança: falhas de push não podem quebrar a operação que as originou.
// `admin` é um cliente Supabase com service_role.
export async function sendPushToFamily(
  admin: any,
  familyId: string,
  category: PushCategory,
  message: FcmMessage,
  options: PushOptions = {},
): Promise<{ sent: number; skipped: number }> {
  const result = { sent: 0, skipped: 0 };
  try {
    if (!fcmConfigured()) return result;
    const { data: targets, error } = await admin.rpc("notification_targets", {
      p_family_id: familyId,
      p_category: category,
    });
    if (error || !Array.isArray(targets)) return result;

    const byUser = new Map<string, { token: string }[]>();
    for (const t of targets) {
      byUser.set(t.user_id, [...(byUser.get(t.user_id) ?? []), { token: t.token }]);
    }
    const dead: string[] = [];
    for (const [userId, tokens] of byUser) {
      const { data: claimId } = await admin.rpc("notification_claim", {
        p_user_id: userId,
        p_family_id: familyId,
        p_category: category,
        p_dedupe_key: options.dedupeKey ?? null,
        p_min_interval: options.minInterval ?? null,
      });
      if (typeof claimId !== "string") {
        result.skipped++;
        continue;
      }
      let ok = 0, failed = 0;
      for (const { token } of tokens) {
        const outcome = await sendFcm(token, {
          ...message,
          data: { ...message.data, category },
        });
        if (outcome === "sent") {
          result.sent++;
          ok++;
        } else {
          failed++;
          if (outcome === "invalid_token") dead.push(token);
        }
      }
      await admin.rpc("notification_log_result", { p_id: claimId, p_sent: ok, p_failed: failed });
    }
    if (dead.length) await admin.rpc("notification_prune_tokens", { p_tokens: dead });
  } catch {
    // ignorado de propósito
  }
  return result;
}
