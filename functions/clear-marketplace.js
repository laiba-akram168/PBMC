/**
 * Clear all existing products and categories from Firestore
 * Run: node clear-marketplace.js
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function deleteCollection(collectionName) {
  console.log(`🗑️  Deleting ${collectionName} collection...`);
  
  const collectionRef = db.collection(collectionName);
  const snapshot = await collectionRef.get();
  
  if (snapshot.empty) {
    console.log(`   ℹ️  ${collectionName} collection is already empty`);
    return;
  }
  
  console.log(`   Found ${snapshot.size} documents`);
  
  // Delete in batches of 500
  const batchSize = 500;
  let batch = db.batch();
  let count = 0;
  let totalDeleted = 0;
  
  for (const doc of snapshot.docs) {
    batch.delete(doc.ref);
    count++;
    totalDeleted++;
    
    if (count >= batchSize) {
      await batch.commit();
      console.log(`   ✅ Deleted ${totalDeleted} documents...`);
      batch = db.batch();
      count = 0;
    }
  }
  
  // Commit remaining
  if (count > 0) {
    await batch.commit();
    console.log(`   ✅ Deleted ${totalDeleted} documents`);
  }
  
  console.log(`✅ ${collectionName} collection cleared!\n`);
}

async function main() {
  try {
    console.log('🚀 Clearing PBMC Marketplace Data\n');
    
    await deleteCollection('Products');
    await deleteCollection('Categories');
    
    console.log('✨ All marketplace data cleared!');
    console.log('\nYou can now run: node seed-products.js\n');
    
    process.exit(0);
  } catch (error) {
    console.error('❌ Error clearing data:', error);
    process.exit(1);
  }
}

main();
