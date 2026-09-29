const admin = require('firebase-admin');


admin.initializeApp({
  projectId: 'e-akshar',
});


const db = admin.firestore();
const TARGET_ACCOUNT_ID = 'akshar_depo';
const DRY_RUN = false;
const BATCH_LIMIT = 450;
const COLLECTIONS = ['receipts'];

// Configured for your timestamp field
const TIMESTAMP_FIELD = 'createdAt'; 

/**
 * Helper to get the start and end of a specific date
 * @param {string} dateStr - Optional date in 'YYYY-MM-DD' format.
 */
function getDateRange(dateStr) {
  let targetDate;
  
  if (dateStr) {
    targetDate = new Date(dateStr);
    // Handle invalid date inputs safely
    if (isNaN(targetDate.getTime())) {
      console.error(`Error: Invalid date format "${dateStr}". Use YYYY-MM-DD.`);
      process.exit(1);
    }
  } else {
    // Default to yesterday
    targetDate = new Date();
    targetDate.setDate(targetDate.getDate() - 1);
  }

  // Start of the target day (00:00:00.000)
  const start = new Date(targetDate.setHours(0, 0, 0, 0));
  // End of the target day (23:59:59.999)
  const end = new Date(targetDate.setHours(23, 59, 59, 999));

  return {
    start: admin.firestore.Timestamp.fromDate(start),
    end: admin.firestore.Timestamp.fromDate(end)
  };
}

async function migrateCollection(collectionName, dateRange) {
  let query = db.collection(collectionName);

  // Apply the date range filters on createdAt
  console.log(`Filtering ${collectionName} from ${dateRange.start.toDate().toISOString()} to ${dateRange.end.toDate().toISOString()}`);
  
  query = query
    .where(TIMESTAMP_FIELD, '>=', dateRange.start)
    .where(TIMESTAMP_FIELD, '<=', dateRange.end);

  const snapshot = await query.get();
  
  if (snapshot.empty) {
    console.log(`No documents found in ${collectionName} for the selected date range.`);
    return;
  }

  let batch = db.batch();
  let batchSize = 0;
  let migratedCount = 0;
  
  for (const doc of snapshot.docs) {
    const data = doc.data();

    const targetRef = db
      .collection('accounts')
      .doc(TARGET_ACCOUNT_ID)
      .collection(collectionName)
      .doc(doc.id);

    const targetData = {
      ...data,
      accountId: TARGET_ACCOUNT_ID,
      migratedFrom: collectionName,
      migratedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    if (DRY_RUN) {
      console.log(
        `[DRY RUN] Would migrate ${collectionName}/${doc.id} -> accounts/${TARGET_ACCOUNT_ID}/${collectionName}/${doc.id}`,
      );
      continue;
    }

    batch.set(targetRef, targetData, { merge: true });
    batchSize += 1;
    migratedCount += 1;

    if (batchSize >= BATCH_LIMIT) {
      await batch.commit();
      console.log(`Committed ${batchSize} writes for ${collectionName}`);
      batch = db.batch();
      batchSize = 0;
    }
  }

  if (!DRY_RUN && batchSize > 0) {
    await batch.commit();
    console.log(`Committed final ${batchSize} writes for ${collectionName}`);
  }

  if (DRY_RUN) {
    console.log(`Dry run complete for ${collectionName}: ${snapshot.size} documents scanned`);
  } else {
    console.log(`Migrated ${migratedCount} documents from ${collectionName}`);
  }
}

async function main() {
  // Capture the date from the command line argument (the third element in process.argv)
  const inputDate = process.argv[2]; 
  const range = getDateRange(inputDate);

  for (const collectionName of COLLECTIONS) {
    await migrateCollection(collectionName, range);
  }
  console.log(DRY_RUN ? 'Dry-run finished' : 'Migration finished');
  process.exit(0);
}

main().catch((error) => {
  console.error('Migration failed:', error);
  process.exit(1);
});
