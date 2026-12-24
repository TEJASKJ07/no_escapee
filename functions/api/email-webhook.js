const crypto = require('crypto');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const { initFirebaseAdmin } = require('../src/firebaseAdmin');
const { notifyNewDeadline } = require('../src/fcm');

function isValidSecret(provided, expected) {
    if (!provided || !expected) return false;
    const a = Buffer.from(provided);
    const b = Buffer.from(expected);
    if (a.length !== b.length) return false;
    return crypto.timingSafeEqual(a, b);
}

function detectSource(from, subject, body) {
    const combined = `${from} ${subject} ${body}`.toLowerCase();
    return combined.includes('turnitin') ? 'turnitin' : 'teams';
}

function extractDueDate(text) {
    const isoMatch = text.match(/\b(\d{4}-\d{2}-\d{2}(?:[T ]\d{2}:\d{2})?)\b/);
    if (isoMatch) {
        const parsed = new Date(isoMatch[1]);
        if (!Number.isNaN(parsed.getTime())) return parsed;
    }
    return new Date(Date.now() + 86400000);
}

module.exports = async function handler(req, res) {
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'Method not allowed' });
        return;
    }

    const provided = String(req.headers['x-webhook-secret'] || '');
    if (!isValidSecret(provided, process.env.WEBHOOK_SECRET)) {
        res.status(401).json({ error: 'Unauthorized' });
        return;
    }

    const { uid, subject, body = '', from = '' } = req.body || {};
    if (!uid || !subject) {
        res.status(400).json({ error: 'uid and subject are required' });
        return;
    }

    initFirebaseAdmin();

    const source = detectSource(String(from), String(subject), String(body));
    const due = extractDueDate(`${subject} ${body}`);
    const hash = crypto
        .createHash('sha256')
        .update(`${uid}|${source}|${subject}`)
        .digest('hex');
    const docId = `${source}_${hash.slice(0, 20)}`;
    const notificationId = parseInt(hash.slice(0, 7), 16) % 2000000;

    const db = getFirestore();
    const ref = db
        .collection('users')
        .doc(String(uid))
        .collection('deadlines')
        .doc(docId);

    const existing = await ref.get();
    const title = String(subject).trim().slice(0, 140);
    const payload = {
        title,
        course: source === 'turnitin' ? 'Turnitin' : 'Teams Assignment',
        source,
        dueAt: Timestamp.fromDate(due),
        priority: due.getTime() - Date.now() <= 86400000 ? 'critical' : 'high',
        notificationId,
    };

    if (existing.exists) {
        await ref.set(payload, { merge: true });
    } else {
        await ref.set({ ...payload, isDone: false });
        await notifyNewDeadline(String(uid), {
            id: docId,
            title,
            dueAtMillis: due.getTime(),
        });
    }

    res.status(200).json({ ok: true, id: docId, source });
};