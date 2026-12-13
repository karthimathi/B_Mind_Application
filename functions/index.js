const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");
const crypto = require("crypto");

admin.initializeApp();
const db = admin.firestore();
const REGION = "asia-south1";

const KEY_ID = defineSecret("RAZORPAY_KEY_ID");
const KEY_SECRET = defineSecret("RAZORPAY_KEY_SECRET");
const WEBHOOK_SECRET = defineSecret("RAZORPAY_WEBHOOK_SECRET");
const PLAN_ID = defineSecret("RAZORPAY_PLAN_ID");

async function rzp(method, path, body) {
  const auth = Buffer.from(`${KEY_ID.value()}:${KEY_SECRET.value()}`).toString("base64");
  const res = await fetch(`https://api.razorpay.com/v1${path}`, {
    method,
    headers: { "Content-Type": "application/json", Authorization: `Basic ${auth}` },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new HttpsError("internal", "Payment service error");
  return data;
}

// Premium lasts until the end of the period that was paid for.
async function grant(uid, endSeconds, status) {
  const ref = db.doc(`users/${uid}`);
  await db.runTransaction(async (t) => {
    const snap = await t.get(ref);
    const old = snap.exists && snap.data().premiumUntil
      ? snap.data().premiumUntil.toMillis() : 0;
    const next = endSeconds * 1000;
    const update = { subscriptionStatus: status };
    if (next > old) update.premiumUntil = admin.firestore.Timestamp.fromMillis(next);
    t.set(ref, update, { merge: true });
  });
}

exports.createSubscription = onCall(
  { region: REGION, secrets: [KEY_ID, KEY_SECRET, PLAN_ID] },
  async (request) => {
    if (!request.auth) throw new HttpsError("unauthenticated", "Please log in");
    const uid = request.auth.uid;
    const data = await rzp("POST", "/subscriptions", {
      plan_id: PLAN_ID.value(),
      total_count: 120,
      customer_notify: 1,
      notes: { uid },
    });
    if (!data.short_url) throw new HttpsError("internal", "Could not start payment");
    await db.doc(`users/${uid}`).set({ subscriptionId: data.id }, { merge: true });
    return { url: data.short_url };
  }
);

exports.refreshPremium = onCall(
  { region: REGION, secrets: [KEY_ID, KEY_SECRET] },
  async (request) => {
    if (!request.auth) throw new HttpsError("unauthenticated", "Please log in");
    const uid = request.auth.uid;
    const snap = await db.doc(`users/${uid}`).get();
    const id = snap.exists ? snap.data().subscriptionId : null;
    if (!id) return { status: "none" };
    const sub = await rzp("GET", `/subscriptions/${id}`);
    if (sub.status === "active" && sub.current_end) {
      await grant(uid, sub.current_end, sub.status);
    }
    return { status: sub.status };
  }
);

exports.cancelSubscription = onCall(
  { region: REGION, secrets: [KEY_ID, KEY_SECRET] },
  async (request) => {
    if (!request.auth) throw new HttpsError("unauthenticated", "Please log in");
    const uid = request.auth.uid;
    const snap = await db.doc(`users/${uid}`).get();
    const id = snap.exists ? snap.data().subscriptionId : null;
    if (!id) throw new HttpsError("not-found", "No subscription found");
    await rzp("POST", `/subscriptions/${id}/cancel`, { cancel_at_cycle_end: 1 });
    await db.doc(`users/${uid}`).set({ subscriptionStatus: "cancelling" }, { merge: true });
    return { ok: true };
  }
);

exports.razorpayWebhook = onRequest(
  { region: REGION, secrets: [WEBHOOK_SECRET] },
  async (req, res) => {
    const sig = req.get("x-razorpay-signature") || "";
    const expected = crypto
      .createHmac("sha256", WEBHOOK_SECRET.value())
      .update(req.rawBody)
      .digest("hex");
    const ok = sig.length === expected.length &&
      crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(expected));
    if (!ok) { res.status(400).send("bad signature"); return; }

    const event = req.body.event;
    const sub = req.body.payload && req.body.payload.subscription &&
      req.body.payload.subscription.entity;
    const uid = sub && sub.notes && sub.notes.uid;
    if (!sub || !uid) { res.status(200).send("ignored"); return; }

    if (["subscription.activated", "subscription.charged"].includes(event) && sub.current_end) {
      await grant(uid, sub.current_end, sub.status);
    } else {
      await db.doc(`users/${uid}`).set({ subscriptionStatus: sub.status }, { merge: true });
    }
    res.status(200).send("ok");
  }
);