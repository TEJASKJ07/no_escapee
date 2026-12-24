const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

async function notifyNewDeadline(uid, deadline) {
    const db = getFirestore();
    const userRef = db.collection('users').doc(uid);
    const snap = await userRef.get();
    const token = snap.data()?.fcmToken;
    if (!token) return;

    try {
        await getMessaging().send({
            token,
            android: { priority: 'high' },
            data: {
                type: 'new_deadline',
                deadlineId: String(deadline.id),
                title: String(deadline.title),
                dueAt: String(deadline.dueAtMillis),
            },
        });
    } catch (err) {
        const code = err?.code || '';
        if (
            code === 'messaging/registration-token-not-registered' ||
            code === 'messaging/invalid-registration-token'
        ) {
            await userRef.update({ fcmToken: FieldValue.delete() });
        }
    }
}

module.exports = { notifyNewDeadline };