const admin = require('firebase-admin');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');

admin.initializeApp();

const db = admin.firestore();


async function sendNotificationToAllDevices(payload) {
  const tokensSnapshot = await db
    .collection('notification_devices')
    .where('enabled', '==', true)
    .get();

  const tokens = tokensSnapshot.docs
    .map((doc) => doc.data()?.token)
    .filter((token) => typeof token === 'string' && token.length > 0);

  if (tokens.length === 0) {
    return { successCount: 0, failureCount: 0 };
  }

  const message = {
    notification: {
      title: payload.title || 'Notification',
      body: payload.body || '',
    },
    data: Object.entries(payload).reduce((acc, [key, value]) => {
      acc[key] = typeof value === 'string' ? value : JSON.stringify(value);
      return acc;
    }, {}),
    android: {
      priority: 'high',
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
        },
      },
    },
    tokens,
  };

  const response = await admin.messaging().sendEachForMulticast(message);

  const invalidTokens = [];
  response.responses.forEach((result, index) => {
    if (!result.success) {
      const errorCode = result.error?.code || '';
      if (errorCode.includes('registration-token-not-registered') || errorCode.includes('invalid-registration-token')) {
        invalidTokens.push(tokens[index]);
      }
    }
  });

  if (invalidTokens.length > 0) {
    const batch = db.batch();
    invalidTokens.forEach((token) => {
      batch.delete(db.collection('notification_devices').doc(token));
    });
    await batch.commit();
  }

  return {
    successCount: response.successCount,
    failureCount: response.failureCount,
  };
}

exports.sendNotificationOnCreate = onDocumentCreated('notification_outbox/{notificationId}', async (event) => {
  const snapshot = event.data;
  if (!snapshot) return;

  const data = snapshot.data() || {};
  if (data.sent) return;

  const payload = data.payload || {};
  const result = await sendNotificationToAllDevices(payload);

  await snapshot.ref.set(
    {
      sent: true,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      lastResult: result,
    },
    { merge: true },
  );
});

exports.retryNotificationOnUpdate = onDocumentUpdated('notification_outbox/{notificationId}', async (event) => {
  const before = event.data?.before?.data() || {};
  const after = event.data?.after?.data() || {};

  if (before.sent === after.sent || after.sent) {
    return;
  }

  const payload = after.payload || {};
  const result = await sendNotificationToAllDevices(payload);

  await event.data.after.ref.set(
    {
      sent: true,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      lastResult: result,
    },
    { merge: true },
  );
});