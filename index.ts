import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { onCall, HttpsError } from "firebase-functions/v2/https";
initializeApp();
const db = getFirestore();
const LIMIT = 5;
function uidOf(req: any): string {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  return uid;
}
async function status(uid: string) {
  const snap = await db.collection("users").doc(uid).get();
  const d = snap.data() ?? {};
  const used = Number(d.freeUsed ?? 0);
  const until = d.premiumUntil?.toMillis?.() ?? 0;
  return {freeUsed:used, freeLimit:LIMIT, premium:d.premium === true || until > Date.now(),
    remainingFree:Math.max(0, LIMIT-used)};
}
export const getUsageStatus = onCall(async req => status(uidOf(req)));
export const recordSuccessfulConversion = onCall(async req => {
  const uid = uidOf(req);
  const op = String(req.data?.operationId ?? "");
  const type = String(req.data?.operationType ?? "conversion").slice(0,60);
  if (!/^[A-Za-z0-9_-]{12,100}$/.test(op)) throw new HttpsError("invalid-argument","Invalid operation ID.");
  const userRef = db.collection("users").doc(uid);
  const opRef = userRef.collection("operations").doc(op);
  await db.runTransaction(async tx => {
    const [u,o] = await Promise.all([tx.get(userRef),tx.get(opRef)]);
    if (o.exists) return;
    const d = u.data() ?? {};
    const until = d.premiumUntil?.toMillis?.() ?? 0;
    const premium = d.premium === true || until > Date.now();
    const used = Number(d.freeUsed ?? 0);
    if (!premium && used >= LIMIT) throw new HttpsError("resource-exhausted","Free conversions exhausted.");
    tx.set(userRef,{freeUsed:premium?used:used+1,updatedAt:FieldValue.serverTimestamp()},{merge:true});
    tx.create(opRef,{type,countedAsFree:!premium,createdAt:FieldValue.serverTimestamp()});
  });
  return status(uid);
});
// Paid entitlement must only be written by a trusted Google Play purchase verifier.
