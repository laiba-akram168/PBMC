/**
 * PBMC Marketplace - Product Removal Script
 * Removes all products and categories from Firestore
 * Run: node remove-products.js
 */

const admin = require('firebase-admin');


const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function deleteCollection(collectionName) {
  const collectionRef = db.collection(collectionName);
  const batchSize = 500;
  let deletedCount = 0;

  console.log(`🗑️  Deleting all documents from ${collectionName}...`);

  let query = collectionRef.limit(batchSize);

  return new Promise((resolve, reject) => {
    deleteQueryBatch(query, resolve, reject);
  });

  async function deleteQueryBatch(query, resolve, reject) {
    try {
      const snapshot = await query.get();

      if (snapshot.size === 0) {
        console.log(`✅ Deleted ${deletedCount} documents from ${collectionName}`);
        resolve();
        return;
      }

      // Delete documents in a batch
      const batch = db.batch();
      snapshot.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });
      await batch.commit();

      deletedCount += snapshot.size;
      console.log(`   Deleted ${snapshot.size} documents (total: ${deletedCount})`);

      // Recurse on the next process tick to avoid stack overflow
      process.nextTick(() => {
        deleteQueryBatch(query, resolve, reject);
      });
    } catch (error) {
      reject(error);
    }
  }
}

// Main execution
async function main() {
  try {
    console.log('🚀 PBMC Marketplace Product Removal\n');
    console.log('⚠️  WARNING: This will delete ALL products and categories!\n');

    // Delete Products collection
    await deleteCollection('Products');

    // Delete Categories collection
    await deleteCollection('Categories');

    console.log('\n✨ Removal complete!');
    console.log('\nAll products and categories have been removed from Firestore.\n');

    process.exit(0);
  } catch (error) {
    console.error('❌ Error removing products:', error);
    process.exit(1);
  }
}

main();
