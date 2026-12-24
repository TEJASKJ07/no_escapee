const crypto = require('crypto');
const ical = require('node-ical');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const { initFirebaseAdmin } = require('../src/firebaseAdmin');
const { notifyNewDeadline } = require('../src/fcm');

initFirebaseAdmin();

function makeIds(rawKey) {
    const hash = crypto.createHash('sha256').update(rawKey).digest('hex');
    return {
        docId: `lms_${hash.slice(0, 20)}`,
        notificationId: parseInt(hash.slice(0, 7), 16) % 2000000,
    };
}

function pickPriority(dueDate, nowMs) {
    const hoursLeft = (dueDate.getTime() - nowMs) / 3600000;
    if (hoursLeft <= 24) return 'critical';
    if (hoursLeft <= 72) return 'high';
    return 'normal';
}

function getCourse(ev) {
    if (Array.isArray(ev.categories) && ev.categories.length > 0) {
        return String(ev.categories[0]).trim();
    }
    if (typeof ev.categories === 'string' && ev.categories.trim()) {
        return ev.categories.trim();
    }
    return String(ev.location || 'LMS').trim();
}

async function run() {
    const db = getFirestore();
    const nowMs = Date.now();
    const usersSnap = await db
        .collection('users')
        .where('lmsIcsUrl', '!=', '')
        .get();
    console.log(`Found ${usersSnap.docs.length} user(s) with lmsIcsUrl`);

    let synced = 0;
    for (const userDoc of usersSnap.docs) {
        const icsUrl = String(userDoc.data().lmsIcsUrl || '').trim();
        if (!icsUrl.startsWith('http')) {
            console.log(`Skipping ${userDoc.id}: invalid lmsIcsUrl`);
            continue;
        }

        let events;
        try {
            events = await ical.async.fromURL(icsUrl);
        } catch (err) {
            console.error(`Failed ICS fetch for ${userDoc.id}:`, err.message);
            continue;
        }

        const col = userDoc.ref.collection('deadlines');
        const vevents = Object.values(events).filter(
            (ev) => ev && ev.type === 'VEVENT'
        );
        console.log(`User ${userDoc.id}: fetched ${vevents.length} VEVENT(s)`);

        for (const ev of vevents) {
            const due = ev.start instanceof Date ? ev.start : new Date(ev.start);
            if (Number.isNaN(due.getTime())) continue;
            if (due.getTime() < nowMs - 86400000 * 7) continue;

            const key = String(ev.uid || `${ev.summary}_${due.toISOString()}`);
            const { docId, notificationId } = makeIds(key);
            const ref = col.doc(docId);
            const existing = await ref.get();
            const title = String(ev.summary || 'LMS Deadline').trim();

            const payload = {
                title,
                course: getCourse(ev),
                source: 'lms',
                dueAt: Timestamp.fromDate(due),
                priority: pickPriority(due, nowMs),
                notificationId,
            };

            if (existing.exists) {
                await ref.set(payload, { merge: true });
            } else {
                await ref.set({ ...payload, isDone: false });
                await notifyNewDeadline(userDoc.id, {
                    id: docId,
                    title,
                    dueAtMillis: due.getTime(),
                });
            }
            synced++;
            console.log(`Synced [${existing.exists ? 'updated' : 'new'}]: ${title} (${due.toISOString()})`);
        }
    }
    console.log(`Done. Total synced: ${synced}`);
}

run()
    .then(() => process.exit(0))
    .catch((err) => {
        console.error(err);
        process.exit(1);
    });