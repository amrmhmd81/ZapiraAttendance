/**
 * ZapiraAttendance (حضور الزبيرة) - Cloudflare Worker Push Notification Server
 *
 * 100% Free Tier (No Credit Card Required):
 * - Instant push notifications via FCM HTTP v1 API:
 *     POST /api/notify/join-request  -> Notify group admin when guest requests to join
 *     POST /api/notify/join-result   -> Notify requester when admin approves/declines
 *     POST /api/notify/reminder      -> Notify all gang members when admin sends instant reminder
 * - Automatic daily push notifications via Cloudflare Cron Trigger (every 15 minutes)
 *
 * Required Cloudflare Secret:
 *   wrangler secret put FIREBASE_SERVICE_ACCOUNT_JSON
 *   (Paste the full JSON downloaded from Firebase Console -> Project Settings -> Service Accounts)
 */

const GOOGLE_TOKEN_URL = "https://oauth2.googleapis.com/token";
const FIREBASE_JWKS_URL =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
};

// In-isolate caches (warm worker instances reuse these safely)
let cachedAccessToken = null;
let cachedAccessTokenExp = 0;
let cachedJwks = null;
let cachedJwksExp = 0;

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      ...CORS_HEADERS,
    },
  });
}

// ============================================================================
// Base64URL & Web Crypto Helpers
// ============================================================================

function base64UrlEncode(input) {
  const bytes =
    typeof input === "string"
      ? new TextEncoder().encode(input)
      : new Uint8Array(input);
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function base64UrlDecodeToBytes(str) {
  const pad = "=".repeat((4 - (str.length % 4)) % 4);
  const base64 = (str + pad).replace(/-/g, "+").replace(/_/g, "/");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

function pemToArrayBuffer(pem) {
  const cleaned = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(cleaned);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

// ============================================================================
// Google Service Account OAuth2 Access Token (RS256 JWT)
// ============================================================================

async function getGoogleAccessToken(env) {
  const nowSec = Math.floor(Date.now() / 1000);
  if (cachedAccessToken && nowSec < cachedAccessTokenExp - 120) {
    return cachedAccessToken;
  }

  if (!env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    throw new Error("Missing FIREBASE_SERVICE_ACCOUNT_JSON secret.");
  }

  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const payload = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope:
        "https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging",
      aud: GOOGLE_TOKEN_URL,
      iat: nowSec,
      exp: nowSec + 3600,
    })
  );

  const signingInput = `${header}.${payload}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );

  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput)
  );
  const jwt = `${signingInput}.${base64UrlEncode(signature)}`;

  const res = await fetch(GOOGLE_TOKEN_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Google OAuth2 failed (${res.status}): ${errText}`);
  }

  const tokenData = await res.json();
  cachedAccessToken = tokenData.access_token;
  cachedAccessTokenExp = nowSec + Number(tokenData.expires_in || 3600);
  return cachedAccessToken;
}

// ============================================================================
// Firebase Auth ID Token Verification (RS256 JWKS)
// ============================================================================

async function getFirebaseJwks() {
  const nowSec = Math.floor(Date.now() / 1000);
  if (cachedJwks && nowSec < cachedJwksExp) {
    return cachedJwks;
  }
  const res = await fetch(FIREBASE_JWKS_URL);
  if (!res.ok) throw new Error(`Failed to fetch Firebase JWKS (${res.status})`);
  const data = await res.json();
  cachedJwks = data.keys || [];
  cachedJwksExp = nowSec + 3600;
  return cachedJwks;
}

async function verifyFirebaseIdToken(authHeader, projectId) {
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    throw new Error("Missing Bearer token");
  }
  const token = authHeader.slice(7).trim();
  const parts = token.split(".");
  if (parts.length !== 3) throw new Error("Malformed JWT");

  const [headerB64, payloadB64, sigB64] = parts;
  const header = JSON.parse(
    new TextDecoder().decode(base64UrlDecodeToBytes(headerB64))
  );
  const payload = JSON.parse(
    new TextDecoder().decode(base64UrlDecodeToBytes(payloadB64))
  );

  if (header.alg !== "RS256" || !header.kid) {
    throw new Error("Invalid JWT header");
  }

  const nowSec = Math.floor(Date.now() / 1000);
  if (payload.aud !== projectId) throw new Error("Invalid aud");
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) {
    throw new Error("Invalid iss");
  }
  if (!payload.sub || typeof payload.sub !== "string") {
    throw new Error("Missing sub");
  }
  if (typeof payload.exp !== "number" || payload.exp <= nowSec) {
    throw new Error("Token expired");
  }
  if (typeof payload.iat !== "number" || payload.iat > nowSec + 300) {
    throw new Error("Invalid iat");
  }

  const keys = await getFirebaseJwks();
  const jwk = keys.find((k) => k.kid === header.kid);
  if (!jwk) throw new Error("Matching JWK not found");

  const publicKey = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"]
  );

  const valid = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    publicKey,
    base64UrlDecodeToBytes(sigB64),
    new TextEncoder().encode(`${headerB64}.${payloadB64}`)
  );

  if (!valid) throw new Error("Invalid JWT signature");
  return payload.sub;
}

// ============================================================================
// Firestore REST API Helpers
// ============================================================================

function decodeFirestoreValue(val) {
  if (!val || typeof val !== "object") return null;
  if ("stringValue" in val) return val.stringValue;
  if ("integerValue" in val) return Number(val.integerValue);
  if ("doubleValue" in val) return Number(val.doubleValue);
  if ("booleanValue" in val) return Boolean(val.booleanValue);
  if ("timestampValue" in val) return val.timestampValue;
  if ("nullValue" in val) return null;
  if ("arrayValue" in val) {
    return (val.arrayValue.values || []).map(decodeFirestoreValue);
  }
  if ("mapValue" in val) {
    return decodeFirestoreFields(val.mapValue.fields || {});
  }
  return null;
}

function decodeFirestoreFields(fields) {
  const out = {};
  for (const [k, v] of Object.entries(fields || {})) {
    out[k] = decodeFirestoreValue(v);
  }
  return out;
}

function docIdFromName(name) {
  const idx = name.lastIndexOf("/");
  return idx >= 0 ? name.slice(idx + 1) : name;
}

async function firestoreGetDoc(projectId, accessToken, docPath) {
  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${docPath}`;
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  if (res.status === 404) return null;
  if (!res.ok) {
    throw new Error(`Firestore GET ${docPath} failed (${res.status})`);
  }
  const json = await res.json();
  return {
    id: docIdFromName(json.name),
    data: decodeFirestoreFields(json.fields),
  };
}

async function firestoreListCollection(projectId, accessToken, collectionPath) {
  const results = [];
  let pageToken = "";

  do {
    const qp = new URLSearchParams({ pageSize: "200" });
    if (pageToken) qp.set("pageToken", pageToken);
    const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${collectionPath}?${qp}`;
    const res = await fetch(url, {
      headers: { Authorization: `Bearer ${accessToken}` },
    });
    if (!res.ok) {
      throw new Error(
        `Firestore LIST ${collectionPath} failed (${res.status})`
      );
    }
    const json = await res.json();
    for (const doc of json.documents || []) {
      results.push({
        id: docIdFromName(doc.name),
        data: decodeFirestoreFields(doc.fields),
      });
    }
    pageToken = json.nextPageToken || "";
  } while (pageToken);

  return results;
}

async function firestoreSetDoc(projectId, accessToken, docPath, fields) {
  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${docPath}`;
  const res = await fetch(url, {
    method: "PATCH",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) {
    throw new Error(`Firestore SET ${docPath} failed (${res.status})`);
  }
}

async function firestoreDeleteDoc(projectId, accessToken, docPath) {
  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${docPath}`;
  await fetch(url, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${accessToken}` },
  });
}

async function firestorePruneUserTokens(projectId, accessToken, uid, validTokens) {
  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/users/${uid}?updateMask.fieldPaths=fcmTokens`;
  await fetch(url, {
    method: "PATCH",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      fields: {
        fcmTokens: {
          arrayValue: {
            values: validTokens.map((t) => ({ stringValue: t })),
          },
        },
      },
    }),
  });
}

// ============================================================================
// FCM HTTP v1 Sender
// ============================================================================

async function sendToUserTokens(env, accessToken, uid, notification, data = {}) {
  const projectId = env.FIREBASE_PROJECT_ID;
  const webAppUrl = env.WEB_APP_URL || "https://zapira-attendance-81.web.app";
  const userDoc = await firestoreGetDoc(projectId, accessToken, `users/${uid}`);
  if (!userDoc) return { sent: 0 };

  const tokens = Array.isArray(userDoc.data.fcmTokens)
    ? userDoc.data.fcmTokens.filter((t) => typeof t === "string" && t.length > 0)
    : [];
  if (tokens.length === 0) return { sent: 0 };

  const fcmUrl = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;
  const invalidTokens = [];
  let sentCount = 0;

  const stringData = {};
  for (const [k, v] of Object.entries(data)) {
    stringData[k] = String(v ?? "");
  }

  await Promise.all(
    tokens.map(async (token) => {
      const res = await fetch(fcmUrl, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token,
            notification: {
              title: notification.title,
              body: notification.body,
            },
            data: stringData,
            android: {
              priority: "HIGH",
              notification: {
                channel_id: "zapira_attendance_channel",
                sound: "default",
              },
            },
            webpush: {
              fcm_options: {
                link: stringData.groupId
                  ? `${webAppUrl}/group/${stringData.groupId}`
                  : webAppUrl,
              },
            },
          },
        }),
      });

      if (res.ok) {
        sentCount++;
      } else {
        const errBody = await res.text();
        if (
          errBody.includes("UNREGISTERED") ||
          errBody.includes("INVALID_ARGUMENT")
        ) {
          invalidTokens.push(token);
        }
      }
    })
  );

  if (invalidTokens.length > 0) {
    const cleaned = tokens.filter((t) => !invalidTokens.includes(t));
    await firestorePruneUserTokens(projectId, accessToken, uid, cleaned);
  }

  return { sent: sentCount, pruned: invalidTokens.length };
}

// ============================================================================
// Schedule Helpers (matching Flutter ClassSession.occursOnDate)
// ============================================================================

function toDateKey(date) {
  const y = String(date.getUTCFullYear()).padStart(4, "0");
  const m = String(date.getUTCMonth() + 1).padStart(2, "0");
  const d = String(date.getUTCDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

function isoWeekday(date) {
  const day = date.getUTCDay(); // 0=Sun..6=Sat
  return day === 0 ? 7 : day; // 1=Mon..7=Sun
}

function isWeeklyClassesPausedOn(group, key) {
  if (!group) return false;
  if (group.termStartDateKey && key < group.termStartDateKey) return true;
  if (group.termEndDateKey && key > group.termEndDateKey) return true;
  const periods = Array.isArray(group.pausedPeriods) ? group.pausedPeriods : [];
  for (const p of periods) {
    if (p && p.startDateKey && p.endDateKey) {
      if (key >= p.startDateKey && key <= p.endDateKey) return true;
    }
  }
  return false;
}

function sessionOccursOn(session, dateObj, group = null) {
  const key = toDateKey(dateObj);
  if (
    Array.isArray(session.excludedDates) &&
    session.excludedDates.includes(key)
  ) {
    return false;
  }
  if (!session.isRecurring) {
    return session.dateKey === key;
  }
  if (isWeeklyClassesPausedOn(group, key)) return false;
  if (Number(session.weekday) !== isoWeekday(dateObj)) return false;
  if (session.startDateKey && key < session.startDateKey) return false;
  if (session.endDateKey && key > session.endDateKey) return false;
  return true;
}

const LINK_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

function generateRandomCode(length = 6) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let out = "";
  for (let i = 0; i < length; i++) {
    out += LINK_CODE_ALPHABET[bytes[i] % LINK_CODE_ALPHABET.length];
  }
  return out;
}

async function createFirebaseCustomToken(env, uid) {
  if (!env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    throw new Error("Missing FIREBASE_SERVICE_ACCOUNT_JSON secret.");
  }
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  const nowSec = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const payload = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      sub: sa.client_email,
      aud: "https://identitytoolkit.googleapis.com/google.identity.identitytoolkit.v1.IdentityToolkit",
      iat: nowSec,
      exp: nowSec + 3600,
      uid,
    })
  );

  const signingInput = `${header}.${payload}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput)
  );
  return `${signingInput}.${base64UrlEncode(signature)}`;
}

async function handleCreateLinkCode(env, callerUid) {
  const projectId = env.FIREBASE_PROJECT_ID;
  const webAppUrl = env.WEB_APP_URL || "https://zapira-attendance-81.web.app";
  const accessToken = await getGoogleAccessToken(env);

  const code = generateRandomCode(6);
  const nowMs = Date.now();
  const expiresInSeconds = 600;
  const expiresAtMs = nowMs + expiresInSeconds * 1000;

  await firestoreSetDoc(projectId, accessToken, `deviceLinkCodes/${code}`, {
    uid: { stringValue: callerUid },
    createdAtMs: { integerValue: String(nowMs) },
    expiresAtMs: { integerValue: String(expiresAtMs) },
  });

  return jsonResponse({
    ok: true,
    code,
    expiresInSeconds,
    linkUrl: `${webAppUrl}/link/${code}`,
  });
}

async function handleRedeemLinkCode(env, body) {
  const raw = String(body.code || "")
    .trim()
    .replace(/[^a-zA-Z0-9]/g, "")
    .toUpperCase();
  if (raw.length < 6 || raw.length > 12) {
    return jsonResponse({ error: "Invalid link code" }, 400);
  }

  const projectId = env.FIREBASE_PROJECT_ID;
  const accessToken = await getGoogleAccessToken(env);
  const docPath = `deviceLinkCodes/${raw}`;
  const doc = await firestoreGetDoc(projectId, accessToken, docPath);

  if (!doc || !doc.data.uid) {
    return jsonResponse({ error: "Link code not found or already used" }, 404);
  }

  // Delete immediately for strict single-use security
  await firestoreDeleteDoc(projectId, accessToken, docPath);

  const expiresAtMs = Number(doc.data.expiresAtMs || 0);
  if (Date.now() > expiresAtMs) {
    return jsonResponse({ error: "Link code expired" }, 410);
  }

  const customToken = await createFirebaseCustomToken(env, doc.data.uid);
  return jsonResponse({ ok: true, customToken });
}

// ============================================================================
// HTTP Route Handlers
// ============================================================================

async function handleJoinRequestNotify(env, callerUid, body) {
  const groupId = String(body.groupId || "").trim();
  if (!groupId) return jsonResponse({ error: "groupId required" }, 400);

  const projectId = env.FIREBASE_PROJECT_ID;
  const accessToken = await getGoogleAccessToken(env);

  // Verify the join request genuinely exists and is pending
  const reqDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `groups/${groupId}/joinRequests/${callerUid}`
  );
  if (!reqDoc || reqDoc.data.status !== "pending") {
    return jsonResponse({ error: "Pending join request not found" }, 403);
  }

  const groupDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `groups/${groupId}`
  );
  if (!groupDoc) return jsonResponse({ error: "Group not found" }, 404);

  const adminId = groupDoc.data.adminId;
  const adminDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `users/${adminId}`
  );
  const locale = adminDoc?.data?.locale || "ar";

  const title =
    locale === "en"
      ? `Join Request • ${groupDoc.data.name}`
      : `طلب انضمام جديد • ${groupDoc.data.name}`;
  const msgBody =
    locale === "en"
      ? `${reqDoc.data.displayName} wants to join your gang. Tap to approve or decline.`
      : `${reqDoc.data.displayName} عايز ينضم لشلة ${groupDoc.data.name}. افتح للموافقة أو الرفض.`;

  const result = await sendToUserTokens(
    env,
    accessToken,
    adminId,
    { title, body: msgBody },
    { type: "join_request", groupId }
  );
  return jsonResponse({ ok: true, ...result });
}

async function handleJoinResultNotify(env, callerUid, body) {
  const groupId = String(body.groupId || "").trim();
  const targetUid = String(body.targetUid || "").trim();
  const status = String(body.status || "").trim();
  if (!groupId || !targetUid || (status !== "approved" && status !== "rejected")) {
    return jsonResponse({ error: "Invalid payload" }, 400);
  }

  const projectId = env.FIREBASE_PROJECT_ID;
  const accessToken = await getGoogleAccessToken(env);

  const groupDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `groups/${groupId}`
  );
  if (!groupDoc || groupDoc.data.adminId !== callerUid) {
    return jsonResponse({ error: "Admin permission required" }, 403);
  }

  // Enforce: no reminders sent if there are no classes scheduled on dateKey
  if (dateKey && /^\d{4}-\d{2}-\d{2}$/.test(dateKey)) {
    const [y, m, d] = dateKey.split("-").map(Number);
    const targetUtc = new Date(Date.UTC(y, m - 1, d));
    const sessions = await firestoreListCollection(
      projectId,
      accessToken,
      `groups/${groupId}/sessions`
    );
    const hasClasses = sessions.some((s) =>
      sessionOccursOn(s.data, targetUtc, groupDoc.data)
    );
    if (!hasClasses) {
      return jsonResponse(
        { error: "No classes scheduled for that day" },
        400
      );
    }
  }

  const userDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `users/${targetUid}`
  );
  const locale = userDoc?.data?.locale || "ar";
  const approved = status === "approved";

  const title =
    locale === "en"
      ? `ZapiraAttendance • ${groupDoc.data.name}`
      : `حضور الزبيرة • ${groupDoc.data.name}`;
  const msgBody = approved
    ? locale === "en"
      ? `You're in! Admin approved your request to join ${groupDoc.data.name}.`
      : `أهلاً بيك! الأدمن وافق على انضمامك لشلة ${groupDoc.data.name}.`
    : locale === "en"
    ? `Your request to join ${groupDoc.data.name} was declined.`
    : `تم رفض طلب انضمامك لشلة ${groupDoc.data.name}.`;

  const result = await sendToUserTokens(
    env,
    accessToken,
    targetUid,
    { title, body: msgBody },
    { type: "join_request_result", groupId, status }
  );
  return jsonResponse({ ok: true, ...result });
}

async function handleManualReminderNotify(env, callerUid, body) {
  const groupId = String(body.groupId || "").trim();
  const title = String(body.title || "").trim().slice(0, 100);
  const msgBody = String(body.body || "").trim().slice(0, 250);
  const dateKey = String(body.dateKey || "").trim();
  if (!groupId || !title || !msgBody) {
    return jsonResponse({ error: "Invalid reminder payload" }, 400);
  }

  const projectId = env.FIREBASE_PROJECT_ID;
  const accessToken = await getGoogleAccessToken(env);

  const groupDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `groups/${groupId}`
  );
  if (!groupDoc || groupDoc.data.adminId !== callerUid) {
    return jsonResponse({ error: "Admin permission required" }, 403);
  }

  // Enforce: no reminders sent if there are no classes scheduled on dateKey
  if (dateKey && /^\d{4}-\d{2}-\d{2}$/.test(dateKey)) {
    const [y, m, d] = dateKey.split("-").map(Number);
    const targetUtc = new Date(Date.UTC(y, m - 1, d));
    const sessions = await firestoreListCollection(
      projectId,
      accessToken,
      `groups/${groupId}/sessions`
    );
    const hasClasses = sessions.some((s) =>
      sessionOccursOn(s.data, targetUtc, groupDoc.data)
    );
    if (!hasClasses) {
      return jsonResponse(
        { error: "No classes scheduled for that day" },
        400
      );
    }
  }

  const memberIds = Array.isArray(groupDoc.data.memberIds)
    ? groupDoc.data.memberIds
    : [];

  let totalSent = 0;
  await Promise.all(
    memberIds.map(async (uid) => {
      const r = await sendToUserTokens(
        env,
        accessToken,
        uid,
        { title, body: msgBody },
        { type: "manual_reminder", groupId, dateKey }
      );
      totalSent += r.sent || 0;
    })
  );

  return jsonResponse({ ok: true, sent: totalSent });
}

async function handleNudgeNotify(env, callerUid, body) {
  const groupId = String(body.groupId || "").trim();
  const targetUid = String(body.targetUid || "").trim();
  const dateKey = String(body.dateKey || "").trim();
  if (!groupId || !targetUid || !dateKey || targetUid === callerUid) {
    return jsonResponse({ error: "Invalid nudge payload" }, 400);
  }

  const projectId = env.FIREBASE_PROJECT_ID;
  const accessToken = await getGoogleAccessToken(env);

  const groupDoc = await firestoreGetDoc(
    projectId,
    accessToken,
    `groups/${groupId}`
  );
  if (!groupDoc) return jsonResponse({ error: "Group not found" }, 404);
  const memberIds = Array.isArray(groupDoc.data.memberIds)
    ? groupDoc.data.memberIds
    : [];
  if (!memberIds.includes(callerUid) || !memberIds.includes(targetUid)) {
    return jsonResponse({ error: "Both users must belong to the group" }, 403);
  }

  // Anti-spam cooldown: max 1 nudge per hour per sender->target->date
  const cooldownMs = 60 * 60 * 1000;
  const logPath = `nudgeLogs/${groupId}_${callerUid}_${targetUid}_${dateKey}`;
  const existingLog = await firestoreGetDoc(projectId, accessToken, logPath);
  const nowMs = Date.now();
  if (existingLog && existingLog.data.lastNudgedAtMs) {
    const elapsed = nowMs - Number(existingLog.data.lastNudgedAtMs);
    if (elapsed < cooldownMs) {
      return jsonResponse(
        {
          error: "cooldown",
          retryAfterSeconds: Math.ceil((cooldownMs - elapsed) / 1000),
        },
        429
      );
    }
  }

  const senderMember = await firestoreGetDoc(
    projectId,
    accessToken,
    `groups/${groupId}/members/${callerUid}`
  );
  const senderName = senderMember?.data?.displayName || "Friend";

  const targetUser = await firestoreGetDoc(
    projectId,
    accessToken,
    `users/${targetUid}`
  );
  const locale = targetUser?.data?.locale || "ar";

  const title =
    locale === "en"
      ? `👀 ${senderName} nudged you • ${groupDoc.data.name}`
      : `👀 ${senderName} بينخزك • ${groupDoc.data.name}`;
  const msgBody =
    locale === "en"
      ? "Are you attending tomorrow? Tap to cast your vote!"
      : "هتحضر بكرة ولا هتفكس؟ ادخل صوّت دلوقتي!";

  await firestoreSetDoc(projectId, accessToken, logPath, {
    lastNudgedAtMs: { integerValue: String(nowMs) },
  });

  const result = await sendToUserTokens(
    env,
    accessToken,
    targetUid,
    { title, body: msgBody },
    { type: "nudge", groupId, dateKey }
  );
  return jsonResponse({ ok: true, ...result });
}

// ============================================================================
// Cron Trigger: Daily Attendance Reminders (Every 15 Minutes)
// ============================================================================

async function runScheduledDailyReminders(env) {
  const projectId = env.FIREBASE_PROJECT_ID;
  const accessToken = await getGoogleAccessToken(env);
  const nowUtc = new Date();

  const groups = await firestoreListCollection(projectId, accessToken, "groups");

  for (const groupDoc of groups) {
    const group = groupDoc.data;
    const offsetMin = Number(group.timezoneOffsetMinutes ?? 120);
    const localNow = new Date(nowUtc.getTime() + offsetMin * 60 * 1000);
    const localMinutes =
      localNow.getUTCHours() * 60 + localNow.getUTCMinutes();
    const targetMinutes =
      Number(group.notificationHour ?? 20) * 60 +
      Number(group.notificationMinute ?? 0);

    // Fire only in the 15-minute window matching the admin's chosen time
    const diff = localMinutes - targetMinutes;
    if (diff < 0 || diff >= 15) continue;

    const tomorrowLocal = new Date(
      Date.UTC(
        localNow.getUTCFullYear(),
        localNow.getUTCMonth(),
        localNow.getUTCDate() + 1
      )
    );
    const tomorrowKey = toDateKey(tomorrowLocal);

    const sessions = await firestoreListCollection(
      projectId,
      accessToken,
      `groups/${groupDoc.id}/sessions`
    );
    const tomorrowSessions = sessions
      .map((s) => s.data)
      .filter((s) => sessionOccursOn(s, tomorrowLocal, group));

    if (tomorrowSessions.length === 0) continue;

    const votes = await firestoreListCollection(
      projectId,
      accessToken,
      `groups/${groupDoc.id}/votes`
    );
    const votedUids = new Set(
      votes
        .map((v) => v.data)
        .filter((v) => v.dateKey === tomorrowKey)
        .map((v) => v.uid)
    );

    const memberIds = Array.isArray(group.memberIds) ? group.memberIds : [];
    const pendingMembers = memberIds.filter((uid) => !votedUids.has(uid));

    await Promise.all(
      pendingMembers.map(async (uid) => {
        const userDoc = await firestoreGetDoc(
          projectId,
          accessToken,
          `users/${uid}`
        );
        const locale = userDoc?.data?.locale || "ar";
        const title =
          locale === "en"
            ? `ZapiraAttendance • ${group.name}`
            : `حضور الزبيرة • ${group.name}`;
        const body =
          locale === "en"
            ? `You have ${tomorrowSessions.length} class(es) tomorrow! Tap to confirm if you're attending.`
            : `بكرة عندكم ${tomorrowSessions.length} محاضرة/سكشن! ادخل أكد هتحضر ولا لا.`;

        await sendToUserTokens(
          env,
          accessToken,
          uid,
          { title, body },
          { type: "daily_reminder", groupId: groupDoc.id, dateKey: tomorrowKey }
        );
      })
    );
  }
}

// ============================================================================
// GitHub Release Auto-Updater & New-Version Push Broadcaster
// ============================================================================

function githubHeaders(env, accept = "application/vnd.github+json") {
  const headers = {
    Accept: accept,
    "User-Agent": "ZapiraAttendance-Worker/1.1",
    "X-GitHub-Api-Version": "2022-11-28",
  };
  const ghToken = String(env.GITHUB_TOKEN || "").trim();
  if (ghToken) {
    headers.Authorization = `Bearer ${ghToken}`;
  }
  return headers;
}

function normalizeVersion(tag) {
  return String(tag || "")
    .trim()
    .replace(/^v/i, "")
    .split("+")[0];
}

function compareSemver(a, b) {
  const pa = normalizeVersion(a)
    .split(".")
    .map((n) => parseInt(n, 10) || 0);
  const pb = normalizeVersion(b)
    .split(".")
    .map((n) => parseInt(n, 10) || 0);
  const len = Math.max(pa.length, pb.length, 3);
  for (let i = 0; i < len; i++) {
    const diff = (pa[i] || 0) - (pb[i] || 0);
    if (diff !== 0) return diff;
  }
  return 0;
}

async function fetchLatestGitHubRelease(env) {
  const repo = env.GITHUB_REPO || "amrmhmd81/ZapiraAttendance";
  const res = await fetch(
    `https://api.github.com/repos/${repo}/releases/latest`,
    { headers: githubHeaders(env) }
  );
  if (!res.ok) {
    throw new Error(`GitHub latest release error (${res.status})`);
  }
  const rel = await res.json();
  const assets = Array.isArray(rel.assets) ? rel.assets : [];
  const apkAsset =
    assets.find((a) => String(a.name || "").toLowerCase().endsWith(".apk")) ||
    null;

  return {
    tag: String(rel.tag_name || ""),
    version: normalizeVersion(rel.tag_name),
    title: String(rel.name || rel.tag_name || ""),
    notes: String(rel.body || ""),
    publishedAt: String(rel.published_at || ""),
    assetId: apkAsset ? String(apkAsset.id) : "",
    fileName: apkAsset ? String(apkAsset.name) : "ZapiraAttendance.apk",
    sizeBytes: apkAsset ? Number(apkAsset.size || 0) : 0,
  };
}

async function handleLatestRelease(request, env) {
  const release = await fetchLatestGitHubRelease(env);
  const origin = new URL(request.url).origin;
  const apkUrl = release.assetId
    ? `${origin}/api/app/download-apk?assetId=${encodeURIComponent(release.assetId)}`
    : "";
  const directDownloadUrl = `${origin}/api/app/download-latest`;
  const minSupportedVersion = normalizeVersion(env.MIN_APP_VERSION || "1.0.0");
  const forceByTag = /\[FORCE\]/i.test(release.notes || "");

  return new Response(
    JSON.stringify({
      ok: true,
      ...release,
      apkUrl,
      directDownloadUrl,
      minSupportedVersion,
      forceUpdate: forceByTag,
    }),
    {
      status: 200,
      headers: {
        "Content-Type": "application/json",
        "Cache-Control": "public, max-age=60",
        ...CORS_HEADERS,
      },
    }
  );
}

async function streamGithubAsset(env, assetId) {
  const repo = env.GITHUB_REPO || "amrmhmd81/ZapiraAttendance";
  const assetApiUrl = `https://api.github.com/repos/${repo}/releases/assets/${assetId}`;

  const firstRes = await fetch(assetApiUrl, {
    headers: githubHeaders(env, "application/octet-stream"),
    redirect: "manual",
  });

  let binaryRes = firstRes;
  if (firstRes.status >= 300 && firstRes.status < 400) {
    const location = firstRes.headers.get("Location");
    if (!location) {
      return jsonResponse({ error: "Missing redirect location" }, 502);
    }
    binaryRes = await fetch(location);
  }

  if (!binaryRes.ok) {
    return jsonResponse(
      { error: `Failed to download APK (${binaryRes.status})` },
      502
    );
  }

  const headers = new Headers({
    "Content-Type": "application/vnd.android.package-archive",
    "Content-Disposition": 'attachment; filename="ZapiraAttendance.apk"',
    ...CORS_HEADERS,
  });
  const contentLength = binaryRes.headers.get("Content-Length");
  if (contentLength) headers.set("Content-Length", contentLength);

  return new Response(binaryRes.body, { status: 200, headers });
}

async function handleDownloadApk(request, env) {
  const url = new URL(request.url);
  const assetId = (url.searchParams.get("assetId") || "").trim();
  if (!/^\d+$/.test(assetId)) {
    return jsonResponse({ error: "Invalid assetId" }, 400);
  }
  return streamGithubAsset(env, assetId);
}

async function handleDownloadLatestApk(env) {
  const release = await fetchLatestGitHubRelease(env);
  if (!release.assetId) {
    return jsonResponse({ error: "No APK asset found in latest release" }, 404);
  }
  return streamGithubAsset(env, release.assetId);
}

async function checkAndBroadcastNewRelease(env) {
  try {
    const latest = await fetchLatestGitHubRelease(env);
    if (!latest.tag || !latest.version) return;

    const projectId = env.FIREBASE_PROJECT_ID;
    const accessToken = await getGoogleAccessToken(env);
    const metaPath = "appMeta/latestRelease";
    const metaDoc = await firestoreGetDoc(projectId, accessToken, metaPath);
    const previousVersion = metaDoc?.data?.version || "";

    // First-time baseline seed (do not blast notification on initial seed)
    if (!previousVersion) {
      await firestoreSetDoc(projectId, accessToken, metaPath, {
        tag: { stringValue: latest.tag },
        version: { stringValue: latest.version },
        updatedAtMs: { integerValue: String(Date.now()) },
      });
      return;
    }

    if (compareSemver(latest.version, previousVersion) <= 0) return;

    // Persist new version first to prevent duplicate blasts
    await firestoreSetDoc(projectId, accessToken, metaPath, {
      tag: { stringValue: latest.tag },
      version: { stringValue: latest.version },
      updatedAtMs: { integerValue: String(Date.now()) },
    });

    const users = await firestoreListCollection(projectId, accessToken, "users");
    await Promise.all(
      users.map(async (u) => {
        const tokens = Array.isArray(u.data.fcmTokens) ? u.data.fcmTokens : [];
        if (tokens.length === 0) return;
        const locale = u.data.locale || "ar";
        const title =
          locale === "en"
            ? `Update Available • v${latest.version}`
            : `تحديث جديد لتطبيق حضور الزبيرة (v${latest.version})`;
        const body =
          locale === "en"
            ? "A new version of ZapiraAttendance is ready. Open the app to update now!"
            : "في تحديث جديد جاهز لتطبيق حضور الزبيرة! افتح التطبيق للتحديث مباشرة.";

        await sendToUserTokens(
          env,
          accessToken,
          u.id,
          { title, body },
          { type: "app_update", version: latest.version, tag: latest.tag }
        );
      })
    );
  } catch (err) {
    console.error("checkAndBroadcastNewRelease error:", err?.message || err);
  }
}

// ============================================================================
// Worker Entrypoint
// ============================================================================

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    if (request.method === "GET" && url.pathname === "/health") {
      return jsonResponse({ ok: true, service: "zapira-attendance-push" });
    }
    if (request.method === "GET" && url.pathname === "/api/app/latest-release") {
      try {
        return await handleLatestRelease(request, env);
      } catch (err) {
        return jsonResponse({ error: err?.message || "Release check failed" }, 502);
      }
    }
    if (request.method === "GET" && url.pathname === "/api/app/download-apk") {
      try {
        return await handleDownloadApk(request, env);
      } catch (err) {
        return jsonResponse({ error: err?.message || "APK download failed" }, 502);
      }
    }
    if (request.method === "GET" && url.pathname === "/api/app/download-latest") {
      try {
        return await handleDownloadLatestApk(env);
      } catch (err) {
        return jsonResponse({ error: err?.message || "APK download failed" }, 502);
      }
    }

    if (request.method !== "POST") {
      return jsonResponse({ error: "Not found" }, 404);
    }

    let body = {};
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: "Invalid JSON body" }, 400);
    }

    // Public single-use link code redemption (Device 2 isn't linked yet)
    if (url.pathname === "/api/auth/redeem-link-code") {
      try {
        return await handleRedeemLinkCode(env, body);
      } catch (err) {
        return jsonResponse(
          { error: err?.message || "Failed to redeem link code" },
          500
        );
      }
    }

    let callerUid;
    try {
      callerUid = await verifyFirebaseIdToken(
        request.headers.get("Authorization"),
        env.FIREBASE_PROJECT_ID
      );
    } catch (err) {
      return jsonResponse({ error: `Unauthorized: ${err.message}` }, 401);
    }

    try {
      if (url.pathname === "/api/auth/create-link-code") {
        return await handleCreateLinkCode(env, callerUid);
      }
      if (url.pathname === "/api/notify/join-request") {
        return await handleJoinRequestNotify(env, callerUid, body);
      }
      if (url.pathname === "/api/notify/join-result") {
        return await handleJoinResultNotify(env, callerUid, body);
      }
      if (url.pathname === "/api/notify/reminder") {
        return await handleManualReminderNotify(env, callerUid, body);
      }
      if (url.pathname === "/api/notify/nudge") {
        return await handleNudgeNotify(env, callerUid, body);
      }
      return jsonResponse({ error: "Route not found" }, 404);
    } catch (err) {
      return jsonResponse(
        { error: err?.message || "Internal server error" },
        500
      );
    }
  },

  async scheduled(_event, env, ctx) {
    ctx.waitUntil(
      Promise.all([
        runScheduledDailyReminders(env),
        checkAndBroadcastNewRelease(env),
      ])
    );
  },
};
