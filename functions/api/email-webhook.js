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
    const m = text.match(
        /\d{4}-\d{2}-\d{2}(?:[T ]\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?(?:Z|[+-]\d{2}:?\d{2})?)?/
    );
    if (!m) return null;
    let s = m[0].replace(' ', 'T');
    if (/^\d{4}-\d{2}-\d{2}$/.test(s)) s += 'T23:59:00+05:30';
    else if (!/(Z|[+-]\d{2}:?\d{2})$/.test(s)) s += '+05:30'; // no zone given: assume IST
    const d = new Date(s);
    return Number.isNaN(d.getTime()) ? null : d.toISOString();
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

    const {
        uid,
        subject,
        body = '',
        from = '',
        dueAt,
        source: explicitSource,
        course: explicitCourse,
    } = req.body || {};
    if (!uid || !subject) {
        res.status(400).json({ error: 'uid and subject are required' });
        return;
    }

    try {
        initFirebaseAdmin();

        const allowedSources = ['lms', 'teams', 'turnitin'];
        const normalizedSource = String(explicitSource || '').toLowerCase();
        const source = allowedSources.includes(normalizedSource)
            ? normalizedSource
            : detectSource(String(from), String(subject), String(body));
        const isoDue =
            (dueAt && extractDueDate(String(dueAt))) ||
            extractDueDate(`${subject} ${body}`);
        const due = isoDue ? new Date(isoDue) : new Date(Date.now() + 86400000);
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
        const defaultCourse =
            source === 'turnitin'
                ? 'Turnitin'
                : source === 'lms'
                    ? 'LMS'
                    : 'Teams Assignment';
        const course = String(explicitCourse || defaultCourse).trim().slice(0, 80);
        const payload = {
            title,
            course: course || defaultCourse,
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

        return res.status(200).json({ ok: true, id: docId, source });
    } catch (err) {
        console.error('email-webhook error:', err);
        return res.status(500).json({ error: 'Internal server error' });
    }
};