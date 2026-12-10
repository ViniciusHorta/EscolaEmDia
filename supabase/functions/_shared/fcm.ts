// Cliente mínimo da API HTTP v1 do Firebase Cloud Messaging.
// A conta de serviço vem do secret FCM_SERVICE_ACCOUNT (JSON completo da chave privada).
type ServiceAccount = { project_id: string; client_email: string; private_key: string };

export type FcmMessage = {
  title: string;
  body: string;
  // Valores sempre texto (exigência do FCM). Ex.: { category, route }.
  data?: Record<string, string>;
};

export type FcmResult = "sent" | "invalid_token" | "failed";

const encoder = new TextEncoder();
const b64url = (input: ArrayBuffer | string) => {
  const bytes = typeof input === "string" ? encoder.encode(input) : new Uint8Array(input);
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

function readServiceAccount(): ServiceAccount | null {
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!raw) return null;
  try {
    const sa = JSON.parse(raw);
    return sa.project_id && sa.client_email && sa.private_key ? sa : null;
  } catch {
    return null;
  }
}

export const fcmConfigured = () => readServiceAccount() !== null;

let cached: { token: string; expiresAt: number } | null = null;

async function accessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.expiresAt - 60 > now) return cached.token;
  const pem = sa.private_key.replace(/-----(BEGIN|END) PRIVATE KEY-----|\s/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const unsigned = `${b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }))}.${
    b64url(JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    }))
  }`;
  const signature = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, encoder.encode(unsigned));
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${b64url(signature)}`,
    }),
  });
  if (!res.ok) throw new Error(`FCM_AUTH_${res.status}`);
  const json = await res.json();
  cached = { token: json.access_token, expiresAt: now + (json.expires_in ?? 3600) };
  return cached.token;
}

export async function sendFcm(token: string, message: FcmMessage): Promise<FcmResult> {
  const sa = readServiceAccount();
  if (!sa) return "failed";
  try {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${await accessToken(sa)}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: message.title, body: message.body },
            data: message.data ?? {},
            android: { priority: "HIGH" },
            apns: { payload: { aps: { sound: "default" } } },
          },
        }),
      },
    );
    if (res.ok) return "sent";
    const err = await res.json().catch(() => null);
    console.error(JSON.stringify({
      domain: "fcm",
      status: res.status,
      code: err?.error?.status,
      message: err?.error?.message,
    }));
    const codes = (err?.error?.details ?? []).map((d: any) => d?.errorCode);
    // Token morto: apagar. INVALID_ARGUMENT genérico (400) pode ser da mensagem, não do token.
    if (res.status === 404 || codes.includes("UNREGISTERED")) return "invalid_token";
    return "failed";
  } catch (error) {
    console.error(JSON.stringify({ domain: "fcm", exception: String(error).slice(0, 200) }));
    return "failed";
  }
}
