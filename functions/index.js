const admin = require("firebase-admin");
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const logger = require("firebase-functions/logger");

admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();

/**
 * Helper to send FCM multicast messages and prune stale/invalid tokens.
 */
async function sendToUserTokens(uid, notification, data = {}) {
  const userSnap = await db.collection("users").doc(uid).get();
  if (!userSnap.exists) return;
  const user = userSnap.data() || {};
  const tokens = Array.isArray(user.fcmTokens) ? user.fcmTokens : [];
  if (tokens.length === 0) return;

  const response = await messaging.sendEachForMulticast({
    tokens,
    notification,
    data,
    android: {
      priority: "high",
      notification: {
        channelId: "zapira_attendance_channel",
        sound: "default",
      },
    },
    webpush: {
      fcmOptions: {
        link: data.groupId
          ? `https://zapira-attendance-81.web.app/group/${data.groupId}`
          : "https://zapira-attendance-81.web.app",
      },
    },
  });

  const invalidTokens = [];
  response.responses.forEach((res, idx) => {
    if (!res.success && res.error) {
      const code = res.error.code;
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        invalidTokens.push(tokens[idx]);
      }
    }
  });

  if (invalidTokens.length > 0) {
    const cleaned = tokens.filter((t) => !invalidTokens.includes(t));
    await db.collection("users").doc(uid).update({
      fcmTokens: cleaned,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
}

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

function sessionOccursOn(session, dateObj) {
  const key = toDateKey(dateObj);
  if (Array.isArray(session.excludedDates) && session.excludedDates.includes(key)) {
    return false;
  }
  if (!session.isRecurring) {
    return session.dateKey === key;
  }
  if (session.weekday !== isoWeekday(dateObj)) return false;
  if (session.startDateKey && key < session.startDateKey) return false;
  if (session.endDateKey && key > session.endDateKey) return false;
  return true;
}

/**
 * 1. Notify Group Admin whenever someone requests to join via invite code/link.
 */
exports.onJoinRequestCreated = onDocumentCreated(
  "groups/{groupId}/joinRequests/{uid}",
  async (event) => {
    const req = event.data?.data();
    const { groupId } = event.params;
    if (!req || req.status !== "pending") return;

    const groupSnap = await db.collection("groups").doc(groupId).get();
    if (!groupSnap.exists) return;
    const group = groupSnap.data();

    const adminSnap = await db.collection("users").doc(group.adminId).get();
    const locale = adminSnap.data()?.locale || "ar";

    const title =
      locale === "en"
        ? `Join Request • ${group.name}`
        : `طلب انضمام جديد • ${group.name}`;
    const body =
      locale === "en"
        ? `${req.displayName} wants to join your gang. Tap to approve or decline.`
        : `${req.displayName} عايز ينضم لشلة ${group.name}. افتح للموافقة أو الرفض.`;

    await sendToUserTokens(
      group.adminId,
      { title, body },
      { type: "join_request", groupId }
    );
  }
);

/**
 * 2. Notify Requester when Admin approves or rejects their join request.
 */
exports.onJoinRequestReviewed = onDocumentUpdated(
  "groups/{groupId}/joinRequests/{uid}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    const { groupId, uid } = event.params;
    if (!before || !after || before.status === after.status) return;
    if (after.status !== "approved" && after.status !== "rejected") return;

    const groupSnap = await db.collection("groups").doc(groupId).get();
    if (!groupSnap.exists) return;
    const group = groupSnap.data();

    const userSnap = await db.collection("users").doc(uid).get();
    const locale = userSnap.data()?.locale || "ar";

    const approved = after.status === "approved";
    const title =
      locale === "en"
        ? `ZapiraAttendance • ${group.name}`
        : `حضور الزبيرة • ${group.name}`;
    const body = approved
      ? locale === "en"
        ? `You're in! Admin approved your request to join ${group.name}.`
        : `أهلاً بيك! الأدمن وافق على انضمامك لشلة ${group.name}.`
      : locale === "en"
      ? `Your request to join ${group.name} was declined.`
      : `تم رفض طلب انضمامك لشلة ${group.name}.`;

    await sendToUserTokens(
      uid,
      { title, body },
      { type: "join_request_result", groupId, status: after.status }
    );
  }
);

/**
 * 3. Send an immediate push notification to all group members when Admin taps
 * "Send Push Reminder Now".
 */
exports.onManualReminderCreated = onDocumentCreated(
  "groups/{groupId}/reminders/{reminderId}",
  async (event) => {
    const reminder = event.data?.data();
    const { groupId } = event.params;
    if (!reminder) return;

    const groupSnap = await db.collection("groups").doc(groupId).get();
    if (!groupSnap.exists) return;
    const memberIds = groupSnap.data()?.memberIds || [];

    await Promise.all(
      memberIds.map((uid) =>
        sendToUserTokens(
          uid,
          { title: reminder.title, body: reminder.body },
          {
            type: "manual_reminder",
            groupId,
            dateKey: reminder.dateKey || "",
          }
        )
      )
    );
  }
);

/**
 * 4. Scheduled every 15 minutes: sends daily group push notifications to remind
 * members to confirm whether they're attending college tomorrow.
 */
exports.scheduledDailyAttendanceReminders = onSchedule(
  { schedule: "every 15 minutes", timeZone: "UTC" },
  async () => {
    const nowUtc = new Date();
    const groupsSnap = await db.collection("groups").get();

    for (const groupDoc of groupsSnap.docs) {
      const group = groupDoc.data();
      const offsetMin = Number(group.timezoneOffsetMinutes ?? 120);
      const localNow = new Date(nowUtc.getTime() + offsetMin * 60 * 1000);
      const localMinutes = localNow.getUTCHours() * 60 + localNow.getUTCMinutes();
      const targetMinutes =
        Number(group.notificationHour ?? 20) * 60 +
        Number(group.notificationMinute ?? 0);

      // Fire when current 15-min window covers the admin's configured time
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

      // Only send if tomorrow actually has at least one lecture or section
      const sessionsSnap = await groupDoc.ref.collection("sessions").get();
      const tomorrowSessions = sessionsSnap.docs
        .map((d) => d.data())
        .filter((s) => sessionOccursOn(s, tomorrowLocal));

      if (tomorrowSessions.length === 0) continue;

      // Skip members who already voted for tomorrow
      const votesSnap = await groupDoc.ref
        .collection("votes")
        .where("dateKey", "==", tomorrowKey)
        .get();
      const votedUids = new Set(votesSnap.docs.map((d) => d.data().uid));

      const memberIds = Array.isArray(group.memberIds) ? group.memberIds : [];
      const pendingMembers = memberIds.filter((uid) => !votedUids.has(uid));

      logger.info(
        `Sending reminders for group ${groupDoc.id} (${tomorrowKey}) to ${pendingMembers.length} members`
      );

      await Promise.all(
        pendingMembers.map(async (uid) => {
          const userSnap = await db.collection("users").doc(uid).get();
          const locale = userSnap.data()?.locale || "ar";
          const title =
            locale === "en"
              ? `ZapiraAttendance • ${group.name}`
              : `حضور الزبيرة • ${group.name}`;
          const body =
            locale === "en"
              ? `You have ${tomorrowSessions.length} class(es) tomorrow! Tap to confirm if you're attending.`
              : `بكرة عندكم ${tomorrowSessions.length} محاضرة/سكشن! ادخل أكد هتحضر ولا لا.`;

          await sendToUserTokens(
            uid,
            { title, body },
            { type: "daily_reminder", groupId: groupDoc.id, dateKey: tomorrowKey }
          );
        })
      );
    }
  }
);
