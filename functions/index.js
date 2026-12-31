const { onRequest } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

const IST_OFFSET_MS = 19800 * 1000; // Asia/Kolkata (UTC+05:30)

function getServerIstInfo(nowMs = Date.now()) {
  const istMs = nowMs + IST_OFFSET_MS;
  const istDate = new Date(istMs);
  const y = istDate.getUTCFullYear();
  const m = String(istDate.getUTCMonth() + 1).padStart(2, '0');
  const d = String(istDate.getUTCDate()).padStart(2, '0');
  const dateKey = `${y}-${m}-${d}`;
  const istDay = Math.floor(istMs / 86400000);
  const nextMidnightIstMs = (istDay + 1) * 86400000;
  const msUntilMidnightIST = Math.max(0, nextMidnightIstMs - istMs);
  return { dateKey, istDay, serverNowMs: nowMs, msUntilMidnightIST };
}

async function verifyCaller(req) {
  const header = req.headers.authorization || '';
  if (!header.startsWith('Bearer ')) return null;
  const token = header.slice(7).trim();
  if (!token) return null;
  return admin.auth().verifyIdToken(token);
}

// Server-authoritative Daily time & privacy-safe rank query
exports.dailyApi = onRequest({ cors: true }, async (req, res) => {
  try {
    const info = getServerIstInfo();
    const path = (req.path || '/').replace(/\/+$/, '') || '/';

    if (req.method === 'GET' && (path === '/' || path === '/time')) {
      return res.json(info);
    }

    const user = await verifyCaller(req);
    if (!user) return res.status(401).json({ error: 'Authentication required.' });

    if (req.method === 'POST' && path === '/submit') {
      const scoreRaw = Number(req.body && req.body.score);
      if (!Number.isFinite(scoreRaw) || scoreRaw < 0 || scoreRaw > 1000) {
        return res.status(400).json({ error: 'Score must be 0..1000.' });
      }
      const score = Math.round(scoreRaw);
      const { dateKey, istDay } = info;
      const entryRef = db.collection('dailyEntries').doc(dateKey).collection('players').doc(user.uid);
      const histRef = db.collection('users').doc(user.uid).collection('history').doc(dateKey);

      const result = await db.runTransaction(async (tx) => {
        const existing = await tx.get(entryRef);
        if (existing.exists) {
          return { alreadySubmitted: true, score: existing.data().score };
        }
        const now = admin.firestore.FieldValue.serverTimestamp();
        tx.set(entryRef, { uid: user.uid, istDay, score, submittedAt: now });
        tx.set(histRef, { dateKey, istDay, score, submittedAt: now });
        return { alreadySubmitted: false, score };
      });

      const allSnap = await db.collection('dailyEntries').doc(dateKey).collection('players').get();
      let higher = 0;
      allSnap.forEach((doc) => {
        if ((doc.data().score || 0) > result.score) higher++;
      });
      return res.json({
        dateKey,
        istDay,
        score: result.score,
        rank: higher + 1,
        totalPlayers: allSnap.size,
        alreadySubmitted: result.alreadySubmitted,
        isFinal: false,
        msUntilMidnightIST: info.msUntilMidnightIST
      });
    }

    if (req.method === 'GET' && path === '/rank') {
      const dateKey = String((req.query && req.query.dateKey) || info.dateKey);
      if (!/^\d{4}-\d{2}-\d{2}$/.test(dateKey)) {
        return res.status(400).json({ error: 'Invalid dateKey.' });
      }
      const mySnap = await db.collection('dailyEntries').doc(dateKey).collection('players').doc(user.uid).get();
      const allSnap = await db.collection('dailyEntries').doc(dateKey).collection('players').get();
      if (!mySnap.exists) {
        return res.json({ dateKey, played: false, totalPlayers: allSnap.size, isFinal: dateKey < info.dateKey });
      }
      const myScore = mySnap.data().score || 0;
      let higher = 0;
      allSnap.forEach((doc) => {
        if ((doc.data().score || 0) > myScore) higher++;
      });
      return res.json({
        dateKey,
        played: true,
        score: myScore,
        rank: higher + 1,
        totalPlayers: allSnap.size,
        isFinal: dateKey < info.dateKey,
        msUntilMidnightIST: info.msUntilMidnightIST
      });
    }

    return res.status(404).json({ error: 'Not found' });
  } catch (err) {
    return res.status(500).json({ error: err.message || 'Server error' });
  }
});
