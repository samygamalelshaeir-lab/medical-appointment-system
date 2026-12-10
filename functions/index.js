'use strict';

const {onSchedule} = require('firebase-functions/v2/scheduler');
const {logger} = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

const db = admin.firestore();
const {Timestamp, FieldValue} = admin.firestore;

const WAITING_LIST = 'waiting_list';
const SLOTS = 'availability_slots';
const NOTIFICATIONS = 'notifications';

const WAITING = 'waiting';
const OFFERED = 'offered';
const DECLINED = 'declined';
const EXPIRED = 'expired';

const SLOT_AVAILABLE = 'available';

const REPLY_TIME_MS = 30 * 60 * 1000;
const TRAVEL_TIME_MS = 15 * 60 * 1000;
const RE_OFFER_WINDOW_MS = 30 * 60 * 1000;
const SWEEP_LIMIT = 200;

function expiryFor(nowMs, slotStartMs) {
  const replyBy = nowMs + REPLY_TIME_MS;
  const latest = slotStartMs - TRAVEL_TIME_MS;
  const expiryMs = Math.min(replyBy, latest);
  return expiryMs > nowMs ? new Date(expiryMs) : null;
}

async function firstWaitingEntry(doctorId) {
  const snapshot = await db
    .collection(WAITING_LIST)
    .where('doctorId', '==', doctorId)
    .where('status', '==', WAITING)
    .orderBy('createdAt')
    .limit(1)
    .get();
  if (snapshot.empty) return null;
  return {id: snapshot.docs[0].id, data: snapshot.docs[0].data()};
}

async function doctorHoldsOpenOffer(doctorId) {
  const snapshot = await db
    .collection(WAITING_LIST)
    .where('doctorId', '==', doctorId)
    .where('status', '==', OFFERED)
    .limit(1)
    .get();
  return !snapshot.empty;
}

async function claimOffer(entryRef, slot, expiresAt) {
  return db.runTransaction(async (transaction) => {
    const current = await transaction.get(entryRef);
    if (!current.exists) return null;
    const data = current.data();
    if ((data.status || '') !== WAITING) return null;
    transaction.update(entryRef, {
      status: OFFERED,
      offerSlotId: slot.id,
      offerStart: slot.startTime,
      offerEnd: slot.endTime,
      offeredAt: FieldValue.serverTimestamp(),
      offerExpiresAt: Timestamp.fromDate(expiresAt),
    });
    return data;
  });
}

async function offerSlotToNextInLine(doctorId, slotId) {
  if (!doctorId || !slotId) return false;

  const slotSnapshot = await db.collection(SLOTS).doc(slotId).get();
  if (!slotSnapshot.exists) return false;
  const slot = {id: slotSnapshot.id, ...slotSnapshot.data()};
  if (!slot.startTime || typeof slot.startTime.toDate !== 'function') return false;

  const nowMs = Date.now();
  if (slot.status !== SLOT_AVAILABLE) return false;
  if (slot.startTime.toDate().getTime() <= nowMs) return false;

  const expiresAt = expiryFor(nowMs, slot.startTime.toDate().getTime());
  if (!expiresAt) return false;
  if (await doctorHoldsOpenOffer(doctorId)) return false;

  const entry = await firstWaitingEntry(doctorId);
  if (!entry) return false;

  const entryRef = db.collection(WAITING_LIST).doc(entry.id);
  const claimed = await claimOffer(entryRef, slot, expiresAt);
  if (!claimed) return false;

  await db.collection(NOTIFICATIONS).add({
    patientId: claimed.patientId,
    kind: 'slot_offer',
    doctorId,
    doctorName: claimed.doctorName || '',
    slotId,
    waitingEntryId: entry.id,
    appointmentId: '',
    startAt: slot.startTime,
    expiresAt: Timestamp.fromDate(expiresAt),
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
  return true;
}

async function expireLapsedOffers(now) {
  const snapshot = await db
    .collection(WAITING_LIST)
    .where('status', '==', OFFERED)
    .where('offerExpiresAt', '<=', now)
    .limit(SWEEP_LIMIT)
    .get();

  let lapsed = 0;
  for (const doc of snapshot.docs) {
    const entry = doc.data();
    const closed = await db.runTransaction(async (transaction) => {
      const current = await transaction.get(doc.ref);
      if (!current.exists) return false;
      const data = current.data();
      if ((data.status || '') !== OFFERED) return false;
      const deadline = data.offerExpiresAt;
      if (!deadline || typeof deadline.toMillis !== 'function') return false;
      if (deadline.toMillis() > now.toMillis()) return false;
      transaction.update(doc.ref, {status: EXPIRED});
      return true;
    });
    if (!closed) continue;
    lapsed += 1;
    await offerSlotToNextInLine(entry.doctorId, entry.offerSlotId);
  }
  return lapsed;
}

async function offerSlotsLeftBehind(now) {
  const since = Timestamp.fromMillis(now.toMillis() - RE_OFFER_WINDOW_MS);
  const snapshot = await db
    .collection(WAITING_LIST)
    .where('status', '==', DECLINED)
    .where('offerExpiresAt', '>=', since)
    .limit(SWEEP_LIMIT)
    .get();

  let offered = 0;
  for (const doc of snapshot.docs) {
    const entry = doc.data();
    if (await offerSlotToNextInLine(entry.doctorId, entry.offerSlotId)) offered += 1;
  }
  return offered;
}

exports.sweepWaitingOffers = onSchedule('every 1 minutes', async () => {
  const now = Timestamp.now();
  const lapsed = await expireLapsedOffers(now);
  const offered = await offerSlotsLeftBehind(now);
  if (lapsed || offered) {
    logger.info('waiting list sweep', {lapsed, offered});
  }
});
