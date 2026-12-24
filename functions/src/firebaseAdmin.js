const { getApps, initializeApp, cert } = require('firebase-admin/app');

function initFirebaseAdmin() {
  if (getApps().length > 0) return;
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw) {
    throw new Error('FIREBASE_SERVICE_ACCOUNT is missing');
  }
  const parsed = JSON.parse(raw);
  if (typeof parsed.private_key === 'string') {
    parsed.private_key = parsed.private_key.replace(/\\n/g, '\n');
  }
  initializeApp({
    credential: cert(parsed),
  });
}

module.exports = { initFirebaseAdmin };