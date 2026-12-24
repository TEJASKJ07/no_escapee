const crypto = require('crypto');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { initFirebaseAdmin } = require('../src/firebaseAdmin');

function isValidSecret(provided, expected) {
  if (!provided || !expected) return false;
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

module.exports = async function handler(req, res) {
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  const provided = String(req.headers['x-webhook-secret'] || '');
  if (!isValidSecret(provided, process.env.WEBHOOK_SECRET)) {
    return res.status(401).json({ error: 'Unauthorized' });
  }

  try {
    initFirebaseAdmin();
    const db = getFirestore();
    const messaging = getMessaging();

    const body =
      typeof req.body === 'string' ? JSON.parse(req.body || '{}') : req.body || {};
    const uid = String(body.uid || '').trim();
    if (!uid) {
      return res.status(400).json({ error: 'Missing uid' });
    }

    const userSnap = await db.collection('users').doc(uid).get();
    const fcmToken = userSnap.data()?.fcmToken;
    if (!fcmToken) {
      return res.status(404).json({ error: 'No fcmToken for uid' });
    }

    const deadlinesSnap = await db
      .collection('users')
      .doc(uid)
      .collection('deadlines')
      .get();
    const pendingCount = deadlinesSnap.docs.filter((doc) => {
      const data = doc.data();
      return data.isDone !== true;
    }).length;

    if (pendingCount === 0) {
      return res.status(200).json({ ok: true, sent: false, pendingCount: 0 });
    }

    await messaging.send({
      token: fcmToken,
      data: {
        type: 'remind_pending',
        pendingCount: String(pendingCount),
      },
      android: {
        priority: 'high',
      },
    });

    return res.status(200).json({ ok: true, sent: true, pendingCount });
  } catch (err) {
    console.error('remind-pending error:', err);
    return res.status(500).json({ error: 'Internal server error' });
  }
};
